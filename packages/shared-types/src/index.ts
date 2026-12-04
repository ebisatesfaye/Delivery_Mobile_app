export type UserRole = 'CUSTOMER' | 'VENDOR' | 'DRIVER' | 'ADMIN';
export type ServiceCategory = 'FOOD' | 'SHOPPING' | 'PACKAGE' | 'LAUNDRY' | 'OTHERS';

export interface User {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: UserRole;
  createdAt: Date;
  updatedAt: Date;
}

export interface Address {
  id: string;
  userId: string;
  neighborhood: string; // e.g. Bole, Kazanchis, Piassa, etc.
  landmark: string;     // e.g. Behind Friendship building, next to Atlas Hotel
  latitude: number;
  longitude: number;
  isDefault: boolean;
  createdAt: Date;
}

export interface Vendor {
  id: string;
  userId: string;
  name: string;
  businessType: 'RESTAURANT' | 'HOTEL' | 'SHOP' | 'SERVICE' | 'OTHER' | string;
  description: string;
  neighborhood: string | null;
  landmark: string | null;
  latitude: number | null;
  longitude: number | null;
  logoUrl?: string | null;
  coverImage: string | null;
  active: boolean;
  rating: number;
  reviewCount: number;
  deliveryTimeRange: string; // e.g. "20-30 min"
  deliveryFee: number;
  createdAt: Date;
  updatedAt: Date;
}

export interface Product {
  id: string;
  vendorId: string;
  vendor?: Vendor;
  name: string;
  description: string;
  price: number; // base price
  imageUrl: string;
  brand: string;
  category: string;
  inStock: boolean;
  active: boolean;
  isPopular: boolean;
  isSpecial: boolean;
  variants?: ProductVariant[];
  addons?: ProductAddon[];
  createdAt: Date;
  updatedAt: Date;
}

export interface ProductVariant {
  id: string;
  productId: string;
  name: string; // e.g. "Single", "Double" or "Regular", "Large"
  additionalPrice: number;
}

export interface ProductAddon {
  id: string;
  productId: string;
  name: string; // e.g. "Extra Ayib", "Kochkocha", "Extra Cheese"
  price: number;
}

// Legacy response aliases remain for existing mobile API consumers.
export type Restaurant = Vendor;
export type MenuItem = Product;
export type MenuVariant = ProductVariant;
export type MenuItemAddon = ProductAddon;

export type OrderStatus = 'PENDING' | 'CONFIRMED' | 'PREPARING' | 'OUT_FOR_DELIVERY' | 'DELIVERED' | 'CANCELLED';
export type PaymentMethod = 'CASH_ON_DELIVERY' | 'TELEBIRR' | 'CHAPA';
export type PaymentStatus = 'PENDING' | 'PAID' | 'FAILED';

export interface Order {
  id: string;
  customerId: string;
  vendorId: string;
  restaurantId?: string;
  status: OrderStatus;
  total: number;
  deliveryFee: number;
  paymentMethod: PaymentMethod;
  paymentStatus: PaymentStatus;
  neighborhood: string;
  landmark: string;
  latitude: number;
  longitude: number;
  createdAt: Date;
  updatedAt: Date;
  items?: OrderItem[];
  restaurantName?: string;
}

export interface OrderItem {
  id: string;
  orderId: string;
  productId: string;
  menuItemId?: string;
  name: string;
  quantity: number;
  price: number; // price at checkout (with variant)
  variantName?: string;
  addons?: OrderAddon[];
}

export interface OrderAddon {
  id: string;
  orderItemId: string;
  name: string;
  price: number;
}

// Request and Response Contracts
export interface AuthResponse {
  token: string;
  user: User;
}

export interface RequestOtpRequest {
  phone: string;
}

export interface VerifyOtpRequest {
  phone: string;
  otp: string;
}

export interface VerifyOtpResponse extends AuthResponse {
  isNewCustomer: boolean;
}

export interface CreateOrderRequest {
  vendorId?: string;
  restaurantId?: string;
  paymentMethod: PaymentMethod;
  neighborhood: string;
  landmark: string;
  latitude: number;
  longitude: number;
  items: {
    productId?: string;
    menuItemId?: string;
    vendorId?: string;
    restaurantId?: string;
    quantity: number;
    variantId?: string;
    addonIds?: string[];
  }[];
}

export interface PromotionalBanner {
  id: string;
  title: string;
  highlightTitle: string;
  subtitle: string;
  ctaText: string;
  imageUrl: string;
  placement: 'HOME' | 'SHOPPING';
  targetType: 'CATEGORY' | 'RESTAURANT' | 'SERVICE' | 'SHOP_CATEGORY' | 'NONE';
  targetId?: string | null;
  sortOrder: number;
  active: boolean;
  createdAt: Date;
  updatedAt: Date;
}

export type ShopVendor = Vendor;
export type ShopProduct = Product;

export interface DeliveryService {
  id: string;
  category: ServiceCategory;
  name: string;
  description: string;
  providerName: string;
  neighborhood: string;
  landmark: string;
  latitude: number;
  longitude: number;
  coverImage: string;
  rating: number;
  estimatedTime: string;
  baseFee: number;
  active: boolean;
  createdAt: Date;
  updatedAt: Date;
}

export interface ServiceRequest {
  id: string;
  customerId: string;
  category: Exclude<ServiceCategory, 'FOOD'>;
  title: string;
  details: string;
  pickupPoint: string;
  dropoffPoint: string;
  neighborhood: string;
  latitude: number;
  longitude: number;
  status: string;
  estimatedFee: number;
  createdAt: Date;
  updatedAt: Date;
}
