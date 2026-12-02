const test = require('node:test');
const assert = require('node:assert/strict');

const { prisma } = require('../dist/utils/prisma');
const bannerController = require('../dist/controllers/banner.controller');
const shopController = require('../dist/controllers/shop.controller');
const restaurantController = require('../dist/controllers/restaurant.controller');
const orderController = require('../dist/controllers/order.controller');
const { publishOrFallback } = require('../dist/utils/redis');
const { getCorsOriginConfig } = require('../dist/utils/socket');

function createMockRes() {
  return {
    statusCode: 200,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
    send(payload) {
      this.body = payload;
      return this;
    },
  };
}

test('getActiveBanners filters by placement and falls back cleanly on P2021', async () => {
  const origFindMany = prisma.promotionalBanner.findMany;
  let capturedArgs = null;

  prisma.promotionalBanner.findMany = async (args) => {
    capturedArgs = args;
    return [{ id: 'b1', placement: 'SHOPPING', title: 'Shop More,' }];
  };

  try {
    const res = createMockRes();
    await bannerController.getActiveBanners({ query: { placement: 'shopping' } }, res);
    assert.equal(res.statusCode, 200);
    assert.equal(capturedArgs.where.placement, 'SHOPPING');
    assert.equal(res.body.length, 1);

    prisma.promotionalBanner.findMany = async () => {
      const err = new Error('Missing table');
      err.code = 'P2021';
      throw err;
    };

    const fallbackRes = createMockRes();
    await bannerController.getActiveBanners({ query: { placement: 'SHOPPING' } }, fallbackRes);
    assert.equal(fallbackRes.statusCode, 200);
    assert.equal(fallbackRes.body[0].placement, 'SHOPPING');
  } finally {
    prisma.promotionalBanner.findMany = origFindMany;
  }
});

test('getShopCategories keeps All first, dynamic categories before More, and More last', async () => {
  const origFindMany = prisma.shopProduct.findMany;
  prisma.shopProduct.findMany = async () => [
    { category: 'Stationery' },
    { category: 'Electronics' },
    { category: 'Beauty' },
  ];

  try {
    const res = createMockRes();
    await shopController.getShopCategories({ query: {} }, res);
    assert.equal(res.statusCode, 200);
    assert.equal(res.body[0], 'All');
    assert.equal(res.body[res.body.length - 1], 'More');
    assert.ok(res.body.includes('Stationery'));
    assert.ok(res.body.indexOf('Stationery') < res.body.indexOf('More'));
  } finally {
    prisma.shopProduct.findMany = origFindMany;
  }
});

test('getShopProducts filters More category and sorts by proximity when lat/lng supplied', async () => {
  const origFindMany = prisma.shopProduct.findMany;
  let capturedWhere = null;

  prisma.shopProduct.findMany = async ({ where }) => {
    capturedWhere = where;
    return [
      {
        id: 'p-far',
        name: 'Far Notebook',
        isPopular: false,
        vendor: { latitude: 9.15, longitude: 36.60 },
      },
      {
        id: 'p-near',
        name: 'Near Notebook',
        isPopular: false,
        vendor: { latitude: 9.0905, longitude: 36.5505 },
      },
    ];
  };

  try {
    const res = createMockRes();
    await shopController.getShopProducts(
      { query: { category: 'More', lat: '9.0900', lng: '36.5500' } },
      res,
    );
    assert.equal(res.statusCode, 200);
    assert.deepEqual(capturedWhere.category.notIn, [
      'Electronics',
      'Fashion',
      'Home & Kitchen',
      'Beauty',
    ]);
    assert.equal(res.body[0].id, 'p-near');
    assert.equal(res.body[1].id, 'p-far');
  } finally {
    prisma.shopProduct.findMany = origFindMany;
  }
});

test('createShopProduct validates positive price and returns 404 for unknown vendor', async () => {
  const origFindVendor = prisma.shopVendor.findUnique;
  prisma.shopVendor.findUnique = async () => null;

  try {
    const badPriceRes = createMockRes();
    await shopController.createShopProduct(
      {
        body: {
          vendorId: 'v1',
          name: 'Test Item',
          description: 'Desc',
          category: 'Electronics',
          price: -10,
          imageUrl: 'https://example.com/a.jpg',
        },
      },
      badPriceRes,
    );
    assert.equal(badPriceRes.statusCode, 400);

    const missingVendorRes = createMockRes();
    await shopController.createShopProduct(
      {
        body: {
          vendorId: 'missing',
          name: 'Test Item',
          description: 'Desc',
          category: 'Electronics',
          price: 100,
          imageUrl: 'https://example.com/a.jpg',
        },
      },
      missingVendorRes,
    );
    assert.equal(missingVendorRes.statusCode, 404);
  } finally {
    prisma.shopVendor.findUnique = origFindVendor;
  }
});

test('getRestaurantById applies Drinks and Specials filters cleanly', async () => {
  const origFindUnique = prisma.restaurant.findUnique;
  const capturedWheres = [];

  prisma.restaurant.findUnique = async ({ include }) => {
    capturedWheres.push(include.menuItems.where);
    return { id: 'r1', name: 'Nekemte Restaurant', menuItems: [] };
  };

  try {
    const drinksRes = createMockRes();
    await restaurantController.getRestaurantById(
      { params: { id: 'r1' }, query: { category: 'Drinks', search: 'juice' } },
      drinksRes,
    );
    assert.equal(drinksRes.statusCode, 200);
    assert.deepEqual(capturedWheres[0].category, { equals: 'Drinks', mode: 'insensitive' });
    assert.ok(Array.isArray(capturedWheres[0].OR));

    const specialsRes = createMockRes();
    await restaurantController.getRestaurantById(
      { params: { id: 'r1' }, query: { category: 'Specials' } },
      specialsRes,
    );
    assert.equal(specialsRes.statusCode, 200);
    assert.equal(capturedWheres[1].isSpecial, true);
  } finally {
    prisma.restaurant.findUnique = origFindUnique;
  }
});

test('createOrder groups restaurant and shop items by source and getOrders formats vendor orders without nulls', async () => {
  const origTx = prisma.$transaction;
  const origFindOrders = prisma.order.findMany;

  prisma.$transaction = async (fn) => {
    const tx = {
      restaurant: {
        findUnique: async ({ where }) => ({
          id: where.id,
          name: 'Nekemte Restaurant',
          coverImage: 'rest.jpg',
          deliveryFee: 50,
          active: true,
        }),
      },
      menuItem: {
        findFirst: async ({ where }) => ({
          id: where.id,
          name: 'Doro Wat',
          price: 180,
          variants: [],
          addons: [],
        }),
      },
      shopProduct: {
        findUnique: async ({ where }) => ({
          id: where.id,
          vendorId: 'v1',
          vendor: { id: 'v1', name: 'Nekemte Tech Hub', coverImage: 'shop.jpg', deliveryFee: 50, active: true },
        }),
        findFirst: async ({ where }) => ({
          id: where.id,
          name: 'Wireless Earbuds',
          brand: 'SoundPro',
          price: 1200,
          active: true,
          inStock: true,
        }),
      },
      shopVendor: {
        findUnique: async ({ where }) => ({
          id: where.id,
          name: 'Nekemte Tech Hub',
          coverImage: 'shop.jpg',
          deliveryFee: 50,
          active: true,
        }),
      },
      order: {
        create: async ({ data }) => ({
          id: data.sourceType === 'RESTAURANT' ? 'ord-rest' : 'ord-shop',
          ...data,
          items: data.items.create,
        }),
      },
    };
    return fn(tx);
  };

  prisma.order.findMany = async () => [
    {
      id: 'ord-shop',
      customerId: 'u1',
      restaurantId: null,
      vendorId: 'v1',
      restaurant: null,
      vendor: { name: 'Nekemte Tech Hub', coverImage: 'shop.jpg' },
      items: [{ id: 'oi1', menuItemId: null, productId: 'p1', name: 'Wireless Earbuds', quantity: 1, price: 1200, addons: [] }],
    },
  ];

  try {
    const createRes = createMockRes();
    await orderController.createOrder(
      {
        user: { id: 'u1', role: 'CUSTOMER', email: 'u1@simbo.local' },
        body: {
          paymentMethod: 'CASH_ON_DELIVERY',
          neighborhood: 'Bake Jama',
          landmark: 'Main Square',
          items: [
            { menuItemId: 'm1', restaurantId: 'r1', quantity: 1 },
            { productId: 'p1', vendorId: 'v1', quantity: 2 },
          ],
        },
      },
      createRes,
    );
    assert.equal(createRes.statusCode, 201);
    assert.equal(createRes.body.orders.length, 2);
    assert.equal(createRes.body.orders[0].total, 230);
    assert.equal(createRes.body.orders[1].total, 2450);

    const listRes = createMockRes();
    await orderController.getOrders(
      { user: { id: 'u1', role: 'CUSTOMER', email: 'u1@simbo.local' } },
      listRes,
    );
    assert.equal(listRes.statusCode, 200);
    assert.equal(listRes.body[0].restaurantId, 'v1');
    assert.equal(listRes.body[0].restaurantName, 'Nekemte Tech Hub');
    assert.equal(listRes.body[0].items[0].menuItemId, 'p1');
  } finally {
    prisma.$transaction = origTx;
    prisma.order.findMany = origFindOrders;
  }
});

test('createOrder derives Render or request host checkoutUrl instead of hardcoded localhost', async () => {
  const origTx = prisma.$transaction;
  const origRenderUrl = process.env.RENDER_EXTERNAL_URL;
  const origPublicUrl = process.env.PUBLIC_URL;

  prisma.$transaction = async () => [
    {
      id: 'ord-pay-1',
      status: 'PENDING',
      customerId: 'u1',
      items: [],
    },
  ];

  try {
    delete process.env.PUBLIC_URL;
    process.env.RENDER_EXTERNAL_URL = 'https://yeroo-delivery-api.onrender.com/';
    const renderRes = createMockRes();
    await orderController.createOrder(
      {
        user: { id: 'u1', role: 'CUSTOMER', email: 'u1@simbo.local' },
        protocol: 'https',
        get: () => 'ignored.example.com',
        body: {
          restaurantId: 'r1',
          paymentMethod: 'TELEBIRR',
          neighborhood: 'Bake Jama',
          landmark: 'Main Square',
          items: [{ menuItemId: 'm1', restaurantId: 'r1', quantity: 1 }],
        },
      },
      renderRes,
    );
    assert.equal(renderRes.statusCode, 201);
    assert.equal(
      renderRes.body.checkoutUrl,
      'https://yeroo-delivery-api.onrender.com/api/payments/mock-checkout?orderId=ord-pay-1&method=TELEBIRR',
    );

    delete process.env.RENDER_EXTERNAL_URL;
    const hostRes = createMockRes();
    await orderController.createOrder(
      {
        user: { id: 'u1', role: 'CUSTOMER', email: 'u1@simbo.local' },
        protocol: 'https',
        get: (h) => (h.toLowerCase() === 'host' ? 'api.yeroo.app' : ''),
        body: {
          restaurantId: 'r1',
          paymentMethod: 'CHAPA',
          neighborhood: 'Bake Jama',
          landmark: 'Main Square',
          items: [{ menuItemId: 'm1', restaurantId: 'r1', quantity: 1 }],
        },
      },
      hostRes,
    );
    assert.equal(hostRes.statusCode, 201);
    assert.equal(
      hostRes.body.checkoutUrl,
      'https://api.yeroo.app/api/payments/mock-checkout?orderId=ord-pay-1&method=CHAPA',
    );
  } finally {
    prisma.$transaction = origTx;
    if (origRenderUrl === undefined) delete process.env.RENDER_EXTERNAL_URL;
    else process.env.RENDER_EXTERNAL_URL = origRenderUrl;
    if (origPublicUrl === undefined) delete process.env.PUBLIC_URL;
    else process.env.PUBLIC_URL = origPublicUrl;
  }
});

test('getCorsOriginConfig and publishOrFallback handle Render env configuration cleanly', async () => {
  const origCors = process.env.CORS_ORIGIN;
  try {
    delete process.env.CORS_ORIGIN;
    assert.equal(getCorsOriginConfig(), '*');

    process.env.CORS_ORIGIN = 'https://admin.yeroo.app, https://yeroo.app';
    assert.deepEqual(getCorsOriginConfig(), ['https://admin.yeroo.app', 'https://yeroo.app']);

    let fallbackCalled = false;
    await publishOrFallback('order_updates', { orderId: 'o1' }, () => {
      fallbackCalled = true;
    });
    assert.equal(fallbackCalled, true);
  } finally {
    if (origCors === undefined) delete process.env.CORS_ORIGIN;
    else process.env.CORS_ORIGIN = origCors;
  }
});
