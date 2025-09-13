# Circulr 🔄

**Circular Economy Tracker on Stacks Blockchain**

Circulr is a smart contract platform that tracks product lifecycles and rewards sustainable practices through blockchain technology. By incentivizing recycling, proper disposal, and circular economy principles, Circulr helps create a more sustainable future.

## Features

- **Product Lifecycle Tracking**: Complete visibility from creation to disposal
- **Tokenized Rewards**: Earn CIRCULR tokens for sustainable actions
- **Ownership Management**: Secure transfer of product ownership
- **Sustainability Scoring**: Rate and track environmental impact
- **Event History**: Immutable record of all product lifecycle events

## Architecture

### Core Components

- **Products**: Registered items with full lifecycle tracking
- **CIRCULR Token**: Fungible token rewarding sustainable practices
- **User Statistics**: Track individual sustainability contributions
- **Lifecycle Events**: Immutable event history for each product

### Lifecycle Stages

1. **Created** - Product registered in system
2. **Distributed** - Product shipped to retailers
3. **Sold** - Product purchased by end consumer
4. **Used** - Product in active use
5. **Recycled** - Product properly recycled
6. **Disposed** - Product responsibly disposed

## Reward System

| Action | CIRCULR Tokens |
|--------|----------------|
| Register Product | 10 tokens |
| Recycle Product | 50 tokens |
| Proper Disposal | 20 tokens |

## Usage

### Register a Product

```clarity
(contract-call? .circulr register-product "PROD-12345" u85)
```

### Update Product Stage

```clarity
(contract-call? .circulr update-stage "PROD-12345" u3 (some "New York") (some "Sold to customer"))
```

### Recycle Product

```clarity
(contract-call? .circulr recycle-product "PROD-12345" (some "RecycleCenter-NYC"))
```

### Transfer Ownership

```clarity
(contract-call? .circulr transfer-ownership "PROD-12345" 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Read Functions

- `get-product`: Retrieve product information
- `get-user-stats`: View user sustainability statistics
- `get-token-balance`: Check CIRCULR token balance
- `get-lifecycle-event`: Get specific lifecycle event
- `get-product-event-count`: Count events for a product

## Security Features

- Owner-only functions for sensitive operations
- Product ownership validation
- Stage progression validation
- Double-recycling prevention

## Sustainability Impact

Circulr promotes circular economy principles by:
- Tracking product lifecycles transparently
- Rewarding recycling and proper disposal
- Creating sustainability scores for users
- Encouraging responsible manufacturing

## Getting Started

1. Deploy the Circulr smart contract
2. Register products with sustainability scores
3. Track lifecycle events
4. Earn tokens through sustainable actions
5. Monitor your sustainability rating

## Contributing

We welcome contributions to make Circulr even better! Please feel free to submit issues, feature requests, or pull requests.
