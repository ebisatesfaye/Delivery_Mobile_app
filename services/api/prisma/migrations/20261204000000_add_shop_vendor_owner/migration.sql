ALTER TABLE "ShopVendor" ADD COLUMN "ownerUserId" TEXT;

CREATE UNIQUE INDEX "ShopVendor_ownerUserId_key" ON "ShopVendor"("ownerUserId");

ALTER TABLE "ShopVendor"
ADD CONSTRAINT "ShopVendor_ownerUserId_fkey"
FOREIGN KEY ("ownerUserId") REFERENCES "User"("id")
ON DELETE SET NULL ON UPDATE CASCADE;
