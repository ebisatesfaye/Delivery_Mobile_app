export type UserRole = 'CUSTOMER' | 'DRIVER' | 'OWNER' | 'ADMIN';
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
    neighborhood: string;
    landmark: string;
    latitude: number;
    longitude: number;
    isDefault: boolean;
    createdAt: Date;
}
export interface Restaurant {
    id: string;
    name: string;
    description: string;
    neighborhood: string;
    landmark: string;
    latitude: number;
    longitude: number;
    coverImage: string;
    active: boolean;
    rating: number;
    deliveryTimeRange: string;
    deliveryFee: number;
    createdAt: Date;
    updatedAt: Date;
}
export interface MenuItem {
    id: string;
    restaurantId: string;
    name: string;
    description: string;
    price: number;
    imageUrl: string;
    category: string;
    active: boolean;
    createdAt: Date;
    updatedAt: Date;
}
export interface MenuVariant {
    id: string;
    menuItemId: string;
    name: string;
    additionalPrice: number;
}
export interface MenuItemAddon {
    id: string;
    menuItemId: string;
    name: string;
    price: number;
}
export type OrderStatus = 'PENDING' | 'CONFIRMED' | 'PREPARING' | 'OUT_FOR_DELIVERY' | 'DELIVERED' | 'CANCELLED';
export type PaymentMethod = 'CASH_ON_DELIVERY' | 'TELEBIRR' | 'CHAPA';
export type PaymentStatus = 'PENDING' | 'PAID' | 'FAILED';
export interface Order {
    id: string;
    customerId: string;
    restaurantId: string;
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
    menuItemId: string;
    name: string;
    quantity: number;
    price: number;
    variantName?: string;
    addons?: OrderAddon[];
}
export interface OrderAddon {
    id: string;
    orderItemId: string;
    name: string;
    price: number;
}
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
    restaurantId: string;
    paymentMethod: PaymentMethod;
    neighborhood: string;
    landmark: string;
    latitude: number;
    longitude: number;
    items: {
        menuItemId: string;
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
export interface ShopVendor {
    id: string;
    name: string;
    description: string;
    neighborhood: string;
    landmark: string;
    latitude: number;
    longitude: number;
    logoUrl?: string | null;
    coverImage: string;
    rating: number;
    reviewCount: number;
    deliveryTimeRange: string;
    deliveryFee: number;
    active: boolean;
    createdAt: Date;
    updatedAt: Date;
}
export interface ShopProduct {
    id: string;
    vendorId: string;
    vendor?: ShopVendor;
    name: string;
    description: string;
    brand: string;
    category: string;
    price: number;
    imageUrl: string;
    rating: number;
    reviewCount: number;
    inStock: boolean;
    active: boolean;
    isPopular: boolean;
    createdAt: Date;
    updatedAt: Date;
}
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
