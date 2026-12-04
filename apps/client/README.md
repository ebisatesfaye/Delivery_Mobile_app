# Simbo Vendor Portal

The Next.js vendor app uses the Simbo API and the shared `Vendor` / `Product` catalog consumed by the delivery app.

## Run locally

Set `NEXT_PUBLIC_API_URL` to the API origin (defaults to `http://localhost:3001`), apply the API migrations, then run:

```sh
npm install --prefix apps/client
npm run vendor:dev
```

## Vendor registration

Vendors register at `/register`. `POST /api/auth/vendor/register` accepts `name`, `email`, `phone`, `password`, `confirmPassword`, and a `licenseFile` object with `name`, `mimeType`, and base64 file contents. The license may be a PDF, JPG, PNG, or WEBP image up to 10 MB. The API saves the file outside the database and stores its private key and metadata on the vendor profile.

Set `VENDOR_LICENSE_DIR` to a persistent, access-controlled volume in deployed environments. License files are not served publicly. The vendor's organization name, email, phone, and password live on its `User` record; business details and optional map coordinates live on its `Vendor` record.

After registration, vendors can edit their organization profile and select latitude/longitude on the map. `/api/vendors` and `/api/products` expose published catalog entries for delivery-app search; `/api/restaurants` and `/api/shop/*` remain compatibility routes for existing mobile clients. Product drafts remain unpublished until a vendor publishes them.

Account settings let the vendor change its email, phone number, and password. Dashboard order and sales totals are scoped to the signed-in vendor and use the `Africa/Addis_Ababa` business day; cancelled orders and delivery fees are excluded from sales.
