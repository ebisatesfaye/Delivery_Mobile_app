export type PortalUser = {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: string;
};

export type VendorProfile = {
  id: string;
  name: string;
  description: string;
  neighborhood: string;
  landmark: string;
  logoUrl: string | null;
  coverImage: string;
};

export type DashboardData = {
  vendor: VendorProfile;
  stats: {
    totalProducts: number;
    totalOrders: number;
    todaysOrders: number;
    todaysSales: number;
  };
  recentOrders: RecentOrder[];
};

export type RecentOrder = {
  id: string;
  total: number;
  createdAt: string;
  customerName: string;
  itemCount: number;
};

export type VendorProduct = {
  id: string;
  name: string;
  description: string;
  brand: string;
  category: string;
  price: number;
  imageUrl: string;
  inStock: boolean;
  active: boolean;
  createdAt: string;
};

export type VendorOrder = {
  id: string;
  total: number;
  createdAt: string;
  customerName: string;
  items: Array<{
    id: string;
    name: string;
    quantity: number;
    price: number;
    variantName?: string | null;
  }>;
  deliveryFee?: number;
};
