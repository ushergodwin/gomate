// TypeScript interfaces generated from Dart models

export interface PassengerRating {
  id: number;
  passengerId: number;
  driverId: number;
  ratingValue: number;
  comment: string;
  createdAt: string; // ISO 8601 date string
  driver?: Driver;
}

export interface DriverRating {
  id: number;
  driverId: number;
  passengerId: number;
  ratingValue: number;
  comment: string;
  createdAt: string; // ISO 8601 date string
  passenger?: Passenger;
}

export interface Trip {
  id: number;
  driverId: number;
  origin: string;
  originLat: number;
  originLng: number;
  destination: string;
  destinationLat: number;
  destinationLng: number;
  amount: number;
  departure: string; // ISO 8601 date string
  startTime: string;
  tripStatus: 'completed' | 'cancelled' | 'upcoming' | 'in_progress';
  paymentStatus: 'pending' | 'success' | 'failed';
  driver?: Driver;
  vehicle?: DriverVehicle;
  startedAt?: string; // ISO 8601 date string
  endedAt?: string; // ISO 8601 date string
  durationMinutes?: number;
  createdAt: string; // ISO 8601 date string
}

export interface TripPassenger {
  id: number;
  tripId: number;
  passengerId: number;
  createdAt: string; // ISO 8601 date string
  passenger?: Passenger;
}

export interface Payment {
  id: number;
  tripId?: number;
  passengerId?: number;
  walletId?: number;
  paymentId?: string;
  status: 'success' | 'failed' | 'pending';
  amount: number;
  currency: string;
  phoneNumber: string;
  createdAt: string; // ISO 8601 date string
  paymentType?: 'trip' | 'wallet_topup';
}

export interface DriverVehicle {
  id: number;
  vehicleName: string;
  vehicleRegNo: string;
  vehiclePicture?: string;
  driver?: Driver;
}

export interface Driver {
  id: number;
  licenseNumber: string;
  userId: number;
  createdAt?: string; // ISO 8601 date string
  rating?: number;
  user?: User;
}

export interface Passenger {
  id: number;
  userId: number;
  createdAt: string; // ISO 8601 date string
  rating?: number;
  user?: User;
}

export type UserRole = 'driver' | 'passenger';

export interface User {
  id: number;
  firstName: string;
  lastName: string;
  dob: string; // ISO 8601 date string
  email: string;
  phoneNumber: string;
  nin?: string;
  isAdmin: boolean;
  createdAt?: string;
  driver?: Driver;
  passenger?: Passenger;
  userAddressId?: number;
}

export interface Address {
  id: number;
  parish: string;
  subCounty: string;
  county: string;
  district: string;
  country: string;
  createdAt: string; // ISO 8601 date string
}

export interface TripDriver {
  id: number;
  userId: number;
  licenseNumber: string;
  firstName: string;
  lastName: string;
  phoneNumber: string;
  rating?: number;
}

export interface TripPair {
  id: number;
  tripId: number;
  driverId: number;
  passengerId: number;
  pairStatus: string;
  paymentMethod: string;
  paymentStatus: string;
  actionAt: string; // ISO 8601 date string
  trip?: Trip;
  driver?: TripDriver;
  passenger?: Passenger;
}

export interface Admin {
  id: number;
  authId: string;
  email: string;
  firstName: string;
  lastName: string;
  role: string;
  lastSignIn?: string; // ISO 8601 date string
  updatedAt: string; // ISO 8601 date string
  createdAt: string; // ISO 8601 date string
}

export type PaymentMethod = 'cash' | 'airtel_money' | 'mtn_momo' | 'wallet';

export interface Wallet {
  id: number;
  userId?: number;
  driverId?: number;
  passengerId?: number;
  balance: number;
  pinHash?: string;
  isActive: boolean;
  createdAt: string; // ISO 8601 date string
  updatedAt: string; // ISO 8601 date string
}

export type TransactionType = 'deposit' | 'withdrawal' | 'transfer' | 'payment' | 'credit' | 'service_fee' | 'refund';

export interface Transaction {
  id: number;
  walletId: number;
  amount: number;
  type: TransactionType;
  description: string;
  relatedWalletId?: number;
  tripId?: number;
  reference?: string;
  balanceBefore: number;
  balanceAfter: number;
  createdAt: string; // ISO 8601 date string
}

export interface ServiceFeeConfig {
  id: number;
  percentage: number;
  appWalletId: number;
  isActive: boolean;
  description?: string;
  createdAt: string; // ISO 8601 date string
  updatedAt: string; // ISO 8601 date string
}

