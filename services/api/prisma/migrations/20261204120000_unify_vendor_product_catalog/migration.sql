-- Consolidate restaurant and shop records into one vendor/product catalog.
-- Keep existing IDs so mobile clients and order history retain their references.

ALTER TABLE "ShopVendor" RENAME TO "Vendor";
ALTER TABLE "Vendor" RENAME CONSTRAINT "ShopVendor_pkey" TO "Vendor_pkey";
ALTER TABLE "Vendor" RENAME COLUMN "ownerUserId" TO "userId";
ALTER INDEX "ShopVendor_ownerUserId_key" RENAME TO "Vendor_userId_key";
ALTER TABLE "Vendor" DROP CONSTRAINT "ShopVendor_ownerUserId_fkey";

-- Existing linked accounts become vendor business accounts. Unlinked legacy
-- listings receive disabled migration accounts so their name stays in User.
UPDATE "User" u
SET "name" = v."name", "role" = 'VENDOR', "updatedAt" = CURRENT_TIMESTAMP
FROM "Vendor" v
WHERE v."userId" = u."id";

INSERT INTO "User" ("id", "name", "email", "phone", "password", "role", "createdAt", "updatedAt")
SELECT 'legacy-shop-' || v."id", v."name", 'legacy-shop-' || v."id" || '@vendor.invalid',
       'legacy-shop-' || v."id", '!disabled!', 'VENDOR', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
FROM "Vendor" v
WHERE v."userId" IS NULL;

UPDATE "Vendor" v
SET "userId" = 'legacy-shop-' || v."id"
WHERE v."userId" IS NULL;

INSERT INTO "User" ("id", "name", "email", "phone", "password", "role", "createdAt", "updatedAt")
SELECT 'legacy-restaurant-' || r."id", r."name", 'legacy-restaurant-' || r."id" || '@vendor.invalid',
       'legacy-restaurant-' || r."id", '!disabled!', 'VENDOR', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
FROM "Restaurant" r;

ALTER TABLE "Vendor" ADD COLUMN "businessType" TEXT NOT NULL DEFAULT 'SHOP';
ALTER TABLE "Vendor" ADD COLUMN "licenseFilePath" TEXT;
ALTER TABLE "Vendor" ADD COLUMN "licenseFileName" TEXT;
ALTER TABLE "Vendor" ADD COLUMN "licenseMimeType" TEXT;
ALTER TABLE "Vendor" ALTER COLUMN "description" SET DEFAULT '';
ALTER TABLE "Vendor" ALTER COLUMN "reviewCount" SET DEFAULT 0;
ALTER TABLE "Vendor" ALTER COLUMN "neighborhood" DROP NOT NULL;
ALTER TABLE "Vendor" ALTER COLUMN "landmark" DROP NOT NULL;
ALTER TABLE "Vendor" ALTER COLUMN "latitude" DROP NOT NULL;
ALTER TABLE "Vendor" ALTER COLUMN "longitude" DROP NOT NULL;
ALTER TABLE "Vendor" ALTER COLUMN "coverImage" DROP NOT NULL;
ALTER TABLE "Vendor" DROP COLUMN "name";
ALTER TABLE "Vendor" ADD CONSTRAINT "Vendor_userId_fkey"
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

INSERT INTO "Vendor" (
  "id", "userId", "businessType", "description", "neighborhood", "landmark",
  "latitude", "longitude", "logoUrl", "coverImage", "rating", "reviewCount",
  "deliveryTimeRange", "deliveryFee", "active", "createdAt", "updatedAt"
)
SELECT r."id", 'legacy-restaurant-' || r."id", 'RESTAURANT', r."description", r."neighborhood",
       r."landmark", r."latitude", r."longitude", r."logoUrl", r."coverImage", r."rating",
       r."reviewCount", r."deliveryTimeRange", r."deliveryFee", r."active", r."createdAt", r."updatedAt"
FROM "Restaurant" r;

ALTER TABLE "ShopProduct" RENAME TO "Product";
ALTER TABLE "Product" RENAME CONSTRAINT "ShopProduct_pkey" TO "Product_pkey";
ALTER TABLE "Product" ADD COLUMN "isSpecial" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "Product" ALTER COLUMN "active" SET DEFAULT false;
ALTER TABLE "Product" ALTER COLUMN "reviewCount" SET DEFAULT 0;
ALTER TABLE "Product" ALTER COLUMN "isPopular" SET DEFAULT false;

INSERT INTO "Product" (
  "id", "vendorId", "name", "description", "brand", "category", "price", "imageUrl",
  "rating", "reviewCount", "inStock", "active", "isPopular", "isSpecial", "createdAt", "updatedAt"
)
SELECT m."id", m."restaurantId", m."name", m."description", '', m."category", m."price", m."imageUrl",
       4.6, 0, true, m."active", m."isSpecial", m."isSpecial", m."createdAt", m."updatedAt"
FROM "MenuItem" m;

CREATE TABLE "ProductVariant" (
  "id" TEXT NOT NULL,
  "productId" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "additionalPrice" DOUBLE PRECISION NOT NULL,
  CONSTRAINT "ProductVariant_pkey" PRIMARY KEY ("id")
);

INSERT INTO "ProductVariant" ("id", "productId", "name", "additionalPrice")
SELECT "id", "menuItemId", "name", "additionalPrice" FROM "MenuVariant";

CREATE TABLE "ProductAddon" (
  "id" TEXT NOT NULL,
  "productId" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "price" DOUBLE PRECISION NOT NULL,
  CONSTRAINT "ProductAddon_pkey" PRIMARY KEY ("id")
);

INSERT INTO "ProductAddon" ("id", "productId", "name", "price")
SELECT "id", "menuItemId", "name", "price" FROM "MenuItemAddon";

ALTER TABLE "ProductVariant" ADD CONSTRAINT "ProductVariant_productId_fkey"
  FOREIGN KEY ("productId") REFERENCES "Product"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ProductAddon" ADD CONSTRAINT "ProductAddon_productId_fkey"
  FOREIGN KEY ("productId") REFERENCES "Product"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Order" DROP CONSTRAINT "Order_restaurantId_fkey";
ALTER TABLE "Order" DROP CONSTRAINT "Order_vendorId_fkey";
UPDATE "Order" SET "vendorId" = COALESCE("vendorId", "restaurantId");
ALTER TABLE "Order" ALTER COLUMN "vendorId" SET NOT NULL;
ALTER TABLE "Order" DROP COLUMN "restaurantId";
ALTER TABLE "Order" DROP COLUMN "sourceType";
ALTER TABLE "Order" ADD CONSTRAINT "Order_vendorId_fkey"
  FOREIGN KEY ("vendorId") REFERENCES "Vendor"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "OrderItem" DROP CONSTRAINT "OrderItem_menuItemId_fkey";
ALTER TABLE "OrderItem" DROP CONSTRAINT "OrderItem_productId_fkey";
UPDATE "OrderItem" SET "productId" = COALESCE("productId", "menuItemId");
ALTER TABLE "OrderItem" ALTER COLUMN "productId" SET NOT NULL;
ALTER TABLE "OrderItem" DROP COLUMN "menuItemId";
ALTER TABLE "OrderItem" ADD CONSTRAINT "OrderItem_productId_fkey"
  FOREIGN KEY ("productId") REFERENCES "Product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "Product" DROP CONSTRAINT "ShopProduct_vendorId_fkey";
ALTER TABLE "Product" ADD CONSTRAINT "Product_vendorId_fkey"
  FOREIGN KEY ("vendorId") REFERENCES "Vendor"("id") ON DELETE CASCADE ON UPDATE CASCADE;

DROP TABLE "MenuItemAddon";
DROP TABLE "MenuVariant";
DROP TABLE "MenuItem";
DROP TABLE "Restaurant";

CREATE INDEX "Vendor_businessType_active_idx" ON "Vendor"("businessType", "active");
CREATE INDEX "Vendor_latitude_longitude_idx" ON "Vendor"("latitude", "longitude");
CREATE INDEX "Product_vendorId_active_inStock_idx" ON "Product"("vendorId", "active", "inStock");
CREATE INDEX "Product_category_active_idx" ON "Product"("category", "active");
CREATE INDEX "Order_vendorId_createdAt_idx" ON "Order"("vendorId", "createdAt");
CREATE INDEX "Order_customerId_createdAt_idx" ON "Order"("customerId", "createdAt");
