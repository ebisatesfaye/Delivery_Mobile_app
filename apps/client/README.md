# Simbo Vendor Portal

The vendor portal is a Next.js app that uses the existing Simbo API.

## Run locally

Set `NEXT_PUBLIC_API_URL` to the API origin (defaults to `http://localhost:3001`), then run:

```sh
npm install
npm run dev
```

## Vendor account setup

Apply the API migration before starting the portal. Existing `ShopVendor` rows remain unassigned until an administrator links a vendor account. An administrator can:

- Link an existing `OWNER` user with `PATCH /api/admin/shop/vendors/:id/owner` and `{ "ownerUserId": "..." }`.
- Create and link a new owner login with `POST /api/admin/shop/vendors/:id/owner-account` and `{ "name": "...", "email": "...", "phone": "...", "password": "..." }`.

New vendors can register their owner account and store together with `POST /api/auth/vendor/register`. Send `{ "name", "email", "phone", "password", "store": { "name", "description", "neighborhood", "landmark", "coverImage", "logoUrl?", "latitude?", "longitude?", "deliveryFee?", "deliveryTimeRange?" } }`. The response includes a login token, the owner account, and the created store.

The portal uses the existing email/password login endpoint. Dashboard requests are scoped to the authenticated owner's linked store. Today's orders and sales use the `Africa/Addis_Ababa` business day; cancelled orders and delivery fees are excluded from sales.
