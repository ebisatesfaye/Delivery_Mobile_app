-- AlterTable
ALTER TABLE "Restaurant" ADD COLUMN "logoUrl" TEXT,
ADD COLUMN "reviewCount" INTEGER NOT NULL DEFAULT 120;

-- AlterTable
ALTER TABLE "MenuItem" ADD COLUMN "isSpecial" BOOLEAN NOT NULL DEFAULT false;

-- AlterTable
ALTER TABLE "PromotionalBanner" ADD COLUMN "placement" TEXT NOT NULL DEFAULT 'HOME';

-- AlterTable
ALTER TABLE "Order" ALTER COLUMN "restaurantId" DROP NOT NULL,
ADD COLUMN "vendorId" TEXT,
ADD COLUMN "sourceType" TEXT NOT NULL DEFAULT 'RESTAURANT';

-- AlterTable
ALTER TABLE "OrderItem" ALTER COLUMN "menuItemId" DROP NOT NULL,
ADD COLUMN "productId" TEXT;

-- CreateTable
CREATE TABLE "ShopVendor" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "neighborhood" TEXT NOT NULL,
    "landmark" TEXT NOT NULL,
    "latitude" DOUBLE PRECISION NOT NULL,
    "longitude" DOUBLE PRECISION NOT NULL,
    "logoUrl" TEXT,
    "coverImage" TEXT NOT NULL,
    "rating" DOUBLE PRECISION NOT NULL DEFAULT 4.7,
    "reviewCount" INTEGER NOT NULL DEFAULT 95,
    "deliveryTimeRange" TEXT NOT NULL DEFAULT '25-40 min',
    "deliveryFee" DOUBLE PRECISION NOT NULL DEFAULT 50.0,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ShopVendor_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ShopProduct" (
    "id" TEXT NOT NULL,
    "vendorId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "brand" TEXT NOT NULL DEFAULT '',
    "category" TEXT NOT NULL,
    "price" DOUBLE PRECISION NOT NULL,
    "imageUrl" TEXT NOT NULL,
    "rating" DOUBLE PRECISION NOT NULL DEFAULT 4.6,
    "reviewCount" INTEGER NOT NULL DEFAULT 64,
    "inStock" BOOLEAN NOT NULL DEFAULT true,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "isPopular" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ShopProduct_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "Order" ADD CONSTRAINT "Order_vendorId_fkey" FOREIGN KEY ("vendorId") REFERENCES "ShopVendor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "OrderItem" ADD CONSTRAINT "OrderItem_productId_fkey" FOREIGN KEY ("productId") REFERENCES "ShopProduct"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ShopProduct" ADD CONSTRAINT "ShopProduct_vendorId_fkey" FOREIGN KEY ("vendorId") REFERENCES "ShopVendor"("id") ON DELETE CASCADE ON UPDATE CASCADE;
