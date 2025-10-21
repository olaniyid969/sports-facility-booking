# Sports Facility Booking Platform

A blockchain-based sports facility booking platform built on the Stacks blockchain using Clarity smart contracts. This system provides transparent and automated management for sports complex operations including court reservations, equipment rentals, and membership management.

## Overview

The Sports Facility Booking Platform revolutionizes how sports facilities manage their operations by providing:

- **Transparent Booking System**: All reservations are recorded on-chain ensuring transparency and immutable scheduling
- **Automated Equipment Management**: Smart contract-based equipment rental and maintenance tracking
- **Membership Integration**: Seamless membership management with blockchain verification
- **Fair Allocation**: Automated scheduling algorithms prevent conflicts and ensure fair access

## Real-World Application

Sports facilities like tennis clubs, basketball courts, and multi-sport complexes currently use basic booking systems that often lack transparency and can have scheduling conflicts. This blockchain solution provides:

- **Immutable Booking Records**: No disputes over reservation times
- **Automated Billing**: Smart contract-based payment processing
- **Equipment Accountability**: Transparent tracking of equipment usage and maintenance
- **Member Benefits**: Automatic application of membership discounts and priority booking

## Smart Contracts

### 1. Facility Scheduler (`facility-scheduler.clar`)
Manages the core booking functionality for sports facilities.

**Key Features:**
- Court/facility reservation management
- Time slot allocation and conflict prevention
- Booking history and analytics
- Cancellation and modification handling
- Priority booking for premium members

**Core Functions:**
- `reserve-facility`: Book a facility for specific time slot
- `cancel-reservation`: Cancel existing booking with refund logic
- `check-availability`: Query available time slots
- `get-booking-details`: Retrieve booking information
- `update-facility-status`: Manage facility availability

### 2. Equipment Manager (`equipment-manager.clar`)
Handles sports equipment rentals and maintenance tracking.

**Key Features:**
- Equipment inventory management
- Rental duration tracking
- Maintenance scheduling
- Usage analytics
- Equipment condition monitoring

**Core Functions:**
- `rent-equipment`: Process equipment rental requests
- `return-equipment`: Handle equipment returns and condition assessment
- `schedule-maintenance`: Plan equipment maintenance
- `check-equipment-status`: Query equipment availability and condition
- `update-inventory`: Manage equipment stock levels

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Stacks Blockchain                        │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────────────┐    ┌─────────────────────────────┐ │
│  │  Facility Scheduler │    │    Equipment Manager       │ │
│  │                     │    │                             │ │
│  │  • Court Bookings   │    │  • Equipment Rentals       │ │
│  │  • Time Management  │    │  • Maintenance Tracking    │ │
│  │  • Member Priority  │    │  • Inventory Management    │ │
│  │  • Conflict Resol.  │    │  • Usage Analytics         │ │
│  └─────────────────────┘    └─────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## Benefits

### For Facility Owners
- **Automated Operations**: Reduce manual scheduling and equipment management
- **Revenue Optimization**: Dynamic pricing and peak hour management
- **Maintenance Planning**: Predictive maintenance based on usage data
- **Transparency**: Clear audit trail for all transactions and bookings

### For Members/Users
- **Fair Access**: Transparent booking system with equal opportunity
- **Real-time Availability**: Instant access to facility and equipment status
- **Membership Benefits**: Automatic discounts and priority access
- **Dispute Resolution**: Immutable records prevent booking conflicts

### For Staff
- **Streamlined Operations**: Automated processes reduce administrative burden
- **Data Insights**: Analytics for better resource allocation
- **Maintenance Alerts**: Proactive equipment maintenance notifications
- **Member Management**: Integrated membership verification and benefits

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for smart contract development
- [Node.js](https://nodejs.org/) for running tests
- [Stacks Wallet](https://www.hiro.so/wallet) for interacting with contracts

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `clarinet test`
4. Deploy contracts: `clarinet deploy`

### Usage
1. **Facility Booking**: Users can browse available time slots and make reservations
2. **Equipment Rental**: Members can rent equipment with automated return tracking
3. **Maintenance Management**: Staff can schedule and track equipment maintenance
4. **Analytics**: Facility owners can access usage statistics and revenue reports

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing Framework**: Vitest
- **Token Standard**: SIP-010 (for payments)

## Security Features

- **Access Control**: Role-based permissions for different user types
- **Input Validation**: Comprehensive validation of all user inputs
- **Reentrancy Protection**: Safe state management in all functions
- **Error Handling**: Graceful handling of edge cases and failures

## Future Enhancements

- **Dynamic Pricing**: Implement surge pricing during peak hours
- **IoT Integration**: Connect with smart locks and sensors
- **Mobile App**: Native mobile application for easier access
- **Multi-facility Support**: Expand to support multiple locations
- **Advanced Analytics**: Machine learning for usage prediction

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your changes
4. Add comprehensive tests
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions or support, please contact our development team or open an issue on GitHub.

---

*Building the future of sports facility management with blockchain technology.*