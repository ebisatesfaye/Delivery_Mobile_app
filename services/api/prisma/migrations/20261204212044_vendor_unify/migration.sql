/*
  Warnings:

  - Made the column `userId` on table `Vendor` required. This step will fail if there are existing NULL values in that column.

*/
-- AlterTable
ALTER TABLE "Vendor" ALTER COLUMN "userId" SET NOT NULL,
ALTER COLUMN "businessType" SET DEFAULT 'OTHER';
