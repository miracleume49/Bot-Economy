# Autonomous Robotics Service Marketplace Contract

A decentralized platform enabling trustless peer-to-peer robotics service transactions through blockchain-based escrow, reputation tracking, and automated payment settlement.

## Overview

This smart contract provides a complete marketplace infrastructure for robotics services, supporting multiple service categories with transparent fee structures and comprehensive lifecycle management. The platform facilitates secure transactions between service providers and customers through an automated escrow system, ensuring trust and accountability in the robotics service economy.

## Key Features

### Core Functionality

- **Provider Registration**: Service providers can register their robotics businesses with detailed profiles
- **Service Catalog**: Comprehensive listing system for various robotics services with hourly rate pricing
- **Automated Escrow**: Secure payment holding during service execution with automatic release upon completion
- **Bidirectional Ratings**: Both customers and providers can rate each other to build reputation
- **Multi-Category Support**: Five distinct service categories covering diverse robotics applications
- **Commission System**: Transparent 2.5% platform fee on all transactions

### Service Categories

The platform supports five primary robotics service categories:

1. **Household Services** (Type 100): Domestic automation and assistance
2. **Logistics Services** (Type 200): Delivery and transportation
3. **Security Services** (Type 300): Surveillance and monitoring
4. **Maintenance Services** (Type 400): Repair and upkeep
5. **Entertainment Services** (Type 500): Recreation and engagement

### Booking Lifecycle States

Bookings progress through a structured lifecycle:

- **Pending** (10): Awaiting provider confirmation
- **Confirmed** (20): Provider has accepted the booking
- **Active** (30): Service is currently being executed
- **Finished** (40): Service completed successfully
- **Cancelled** (50): Booking terminated before completion
- **Disputed** (60): Under dispute resolution

## Contract Architecture

### Data Structures

#### Service Provider Registry
Stores comprehensive provider profiles including:
- Company name and business description
- Activity status and service count
- Cumulative revenue tracking
- Aggregate reputation scores
- Total customer reviews
- Registration timestamp

#### Service Catalog
Maintains detailed service listings with:
- Provider information
- Service title and description
- Category classification
- Hourly rate pricing
- Availability status
- Performance metrics
- Customer ratings

#### Booking Records
Tracks complete transaction history:
- Service and participant references
- Scheduling information
- Payment calculations
- Current state tracking
- Completion timestamps
- Satisfaction ratings from both parties

### Financial Management

**Escrow System**: All customer payments are held in a secure escrow vault during service execution. Funds are only released to providers upon successful completion, with the platform commission automatically deducted.

**Commission Rate**: The platform charges 2.5% (250 basis points) on all transactions, calculated from the total service cost.

## Public Functions

### Provider Management

#### register-as-service-provider
Register as a new robotics service provider on the platform.

**Parameters:**
- `business-name` (string-ascii 50): Company or business name
- `service-description` (string-ascii 200): Detailed business description

**Returns:** Success confirmation or error

**Validations:**
- Prevents duplicate registrations
- Requires non-empty business name and description

#### modify-provider-profile
Update existing provider profile information and availability status.

**Parameters:**
- `updated-name` (string-ascii 50): New business name
- `updated-description` (string-ascii 200): New business description
- `active-status` (bool): Current availability status

**Returns:** Success confirmation or error

**Access Control:** Only callable by the registered provider

### Service Catalog Management

#### publish-service-offering
Create a new service listing in the marketplace catalog.

**Parameters:**
- `service-title` (string-ascii 100): Service name
- `service-description` (string-ascii 300): Detailed service description
- `category-type` (uint): Service category identifier
- `hourly-rate` (uint): Price per hour in microSTX

**Returns:** Unique service identifier

**Validations:**
- Provider must be registered and active
- Valid service category required
- Hourly rate must be greater than zero

#### modify-service-listing
Update existing service listing details and availability.

**Parameters:**
- `service-identifier` (uint): Service ID to update
- `updated-title` (string-ascii 100): New service title
- `updated-description` (string-ascii 300): New service description
- `updated-rate` (uint): New hourly rate
- `availability-status` (bool): Current availability

**Returns:** Success confirmation or error

**Access Control:** Only service owner can update

### Booking Management

#### create-service-booking
Create a new booking request with automatic escrow funding.

**Parameters:**
- `service-identifier` (uint): ID of service to book
- `scheduled-start-block` (uint): Block height for service start
- `duration-in-hours` (uint): Service duration

**Returns:** Unique booking identifier

**Process:**
1. Validates service availability
2. Calculates total cost and commission
3. Transfers payment to escrow
4. Creates booking record

**Validations:**
- Service must be available
- Customer cannot book their own service
- Duration must be positive
- Start block must be in the future

#### confirm-booking-acceptance
Provider confirms acceptance of a pending booking.

**Parameters:**
- `booking-identifier` (uint): Booking ID to confirm

**Returns:** Success confirmation or error

**State Transition:** Pending to Confirmed

#### initiate-service-execution
Provider starts service execution at scheduled time.

**Parameters:**
- `booking-identifier` (uint): Booking ID to start

**Returns:** Success confirmation or error

**State Transition:** Confirmed to Active

**Validation:** Current block height must meet or exceed scheduled start

#### finalize-service-completion
Complete the service and trigger payment release.

**Parameters:**
- `booking-identifier` (uint): Booking ID to finalize

**Returns:** Success confirmation or error

**Process:**
1. Validates active booking state
2. Calculates provider payment after commission
3. Transfers payment to provider
4. Updates platform revenue
5. Records completion timestamp
6. Updates provider earnings

**State Transition:** Active to Finished

#### cancel-service-booking
Cancel a booking with full refund to customer.

**Parameters:**
- `booking-identifier` (uint): Booking ID to cancel

**Returns:** Success confirmation or error

**Access Control:** Callable by customer or provider

**Availability:** Only before service execution begins (Pending or Confirmed states)

**Process:**
1. Returns full payment to customer
2. Updates booking state
3. Removes escrow hold

### Rating System

#### record-satisfaction-rating
Submit satisfaction rating after service completion.

**Parameters:**
- `booking-identifier` (uint): Booking ID to rate
- `satisfaction-score` (uint): Rating value (1-5)
- `rating-from-customer` (bool): True if customer rating, false if provider rating

**Returns:** Success confirmation or error

**Validations:**
- Booking must be in finished state
- Rating must be between 1 and 5
- Each party can only rate once

**Updates:**
- Service rating metrics
- Provider reputation scores
- Booking record with rating

### Administrative Functions

#### withdraw-platform-revenue
Withdraw accumulated platform commission fees.

**Parameters:**
- `withdrawal-amount` (uint): Amount to withdraw in microSTX

**Returns:** Success confirmation or error

**Access Control:** Platform administrator only

**Validation:** Withdrawal amount cannot exceed accumulated revenue

## Read-Only Functions

### Query Functions

#### fetch-provider-profile
Retrieve complete provider profile information.

**Parameters:**
- `provider-address` (principal): Provider's wallet address

**Returns:** Provider profile data or none

#### fetch-service-details
Retrieve complete service listing information.

**Parameters:**
- `service-identifier` (uint): Service ID

**Returns:** Service data or none

#### fetch-booking-details
Retrieve complete booking record information.

**Parameters:**
- `booking-identifier` (uint): Booking ID

**Returns:** Booking data or none

#### calculate-provider-average-rating
Calculate provider's average reputation score.

**Parameters:**
- `provider-address` (principal): Provider's wallet address

**Returns:** Average rating or none

#### calculate-service-average-rating
Calculate service's average customer satisfaction score.

**Parameters:**
- `service-identifier` (uint): Service ID

**Returns:** Average rating or none

#### fetch-platform-revenue-balance
Get current accumulated platform commission balance.

**Returns:** Total revenue in microSTX

#### fetch-booking-escrow-balance
Get escrowed payment amount for a specific booking.

**Parameters:**
- `booking-identifier` (uint): Booking ID

**Returns:** Escrowed amount or none

#### fetch-provider-service-count
Get total count of services published by a provider.

**Parameters:**
- `provider-address` (principal): Provider's wallet address

**Returns:** Service count

#### verify-provider-registration
Check if an address is registered as a provider.

**Parameters:**
- `provider-address` (principal): Provider's wallet address

**Returns:** Boolean registration status

#### fetch-platform-statistics
Get comprehensive platform statistics and configuration.

**Returns:** Object containing:
- Accumulated revenue
- Next service identifier
- Next booking identifier
- Commission rate

## Error Codes

The contract uses standardized error codes for validation and access control:

- `ERR-INVALID-PARAMETERS` (4000): Invalid input parameters
- `ERR-UNAUTHORIZED-ACCESS` (4001): Unauthorized operation attempt
- `ERR-PROVIDER-ALREADY-EXISTS` (4002): Provider already registered
- `ERR-INSUFFICIENT-FUNDS` (4003): Insufficient balance for operation
- `ERR-RESOURCE-NOT-FOUND` (4004): Requested resource does not exist
- `ERR-SERVICE-UNAVAILABLE` (4005): Service not currently available
- `ERR-BOOKING-NOT-ACTIVE` (4006): Booking not in active state
- `ERR-INVALID-STATE-TRANSITION` (4007): Invalid lifecycle state change
- `ERR-OPERATION-ALREADY-COMPLETED` (4008): Operation already performed
- `ERR-RATING-OUT-OF-BOUNDS` (4009): Rating value outside valid range

## Usage Examples

### Registering as a Provider

```clarity
(contract-call? .robotics-marketplace register-as-service-provider 
  "RoboClean Services" 
  "Professional autonomous cleaning robots for residential and commercial spaces")
```

### Publishing a Service

```clarity
(contract-call? .robotics-marketplace publish-service-offering 
  "Automated Floor Cleaning" 
  "AI-powered floor cleaning robots with advanced obstacle detection and multi-surface capability" 
  u100 
  u50000)
```

### Creating a Booking

```clarity
(contract-call? .robotics-marketplace create-service-booking 
  u1001 
  u1000500 
  u3)
```

### Rating a Completed Service

```clarity
(contract-call? .robotics-marketplace record-satisfaction-rating 
  u2001 
  u5 
  true)
```

## Security Considerations

### Access Control
- Provider-only functions verify caller identity
- Administrative functions restricted to platform owner
- Self-booking prevention mechanism

### Financial Security
- Escrow system prevents payment disputes
- Automatic commission calculation
- Refund mechanism for cancelled bookings
- Balance validation before withdrawals

### State Management
- Strict state transition validation
- One-time rating enforcement
- Completion verification before payment release

## Platform Economics

### Commission Structure
The platform operates on a 2.5% commission model, calculated as 250 basis points per 10,000. For a service costing 100,000 microSTX, the breakdown would be:

- Total payment: 100,000 microSTX
- Platform commission: 2,500 microSTX (2.5%)
- Provider payment: 97,500 microSTX (97.5%)

### Revenue Model
Platform revenue accumulates from commissions on all completed transactions. The administrator can withdraw funds at any time, subject to available balance constraints.