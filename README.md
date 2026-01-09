A blockchain-based solution for authenticating artworks and preventing forgery through immutable provenance tracking.

## Overview

The Art Provenance Registry provides a decentralized platform where art collectors, galleries, museums, and artists can register artworks, track ownership transfers, verify authenticity, and maintain comprehensive provenance records on the blockchain. Each artwork receives a unique digital identity that cannot be altered or forged, ensuring trust and transparency in the art market.

## Core Features

### Artwork Registration
- Register new artworks with detailed metadata (title, artist, year, medium, dimensions)
- Generate unique artwork identifiers
- Record initial owner and registration timestamp
- Support for physical certificate numbers

### Provenance Tracking
- Complete ownership history for every artwork
- Transfer records with timestamps and transaction details
- Verification status tracking
- Authentication by authorized experts

### Authentication System
- Expert verifier management and authorization
- Multi-level authentication process
- Verification records with notes and timestamps
- Authentication status for dispute resolution

### Ownership Management
- Secure ownership transfers between principals
- Transfer history preservation
- Current owner verification
- Ownership dispute flagging

### Gallery & Institution Support
- Gallery registration and management
- Exhibition history tracking
- Institution verification
- Location tracking for artworks

## Smart Contract Functions

### Public Functions
- `register-artwork`: Register a new artwork with complete metadata
- `transfer-ownership`: Transfer artwork to a new owner
- `verify-artwork`: Expert authentication of artwork legitimacy
- `register-gallery`: Add a gallery or institution to the registry
- `add-exhibition-record`: Document artwork exhibitions
- `flag-dispute`: Report authenticity concerns
- `resolve-dispute`: Close resolved disputes
- `update-artwork-location`: Track current artwork location
- `add-expert-verifier`: Authorize authentication experts
- `remove-expert-verifier`: Revoke expert authorization

### Read-Only Functions
- `get-artwork-details`: Retrieve complete artwork information
- `get-ownership-history`: View full provenance chain
- `get-verification-status`: Check authentication status
- `is-expert-verifier`: Verify expert authorization
- `get-gallery-info`: Access gallery details
- `get-exhibition-history`: View exhibition records
- `check-artwork-exists`: Confirm artwork registration

## Technical Specifications

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Contract Size**: ~200+ lines
- **Data Structures**: Maps for artworks, galleries, ownership, verifications
- **Security**: Principal-based access control, dispute flagging

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone or navigate to the project
cd art-provenance-registry

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage Examples

### Registering an Artwork
```clarity
(contract-call? .art-provenance-registry register-artwork 
  "Starry Night" 
  "Vincent van Gogh" 
  u1889 
  "Oil on canvas" 
  "73.7 cm × 92.1 cm" 
  "CERT-001")
```

### Transferring Ownership
```clarity
(contract-call? .art-provenance-registry transfer-ownership 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Verifying Artwork
```clarity
(contract-call? .art-provenance-registry verify-artwork 
  u1 
  "Authenticated by expert analysis and provenance research")
```

## Security Considerations

- Only registered experts can verify artworks
- Ownership transfers require current owner authorization
- Dispute flags provide transparency for contested authenticity
- Immutable record keeping prevents historical tampering

## Future Enhancements

- Integration with physical artwork tagging (NFC, QR codes)
- Decentralized storage for artwork images and documentation
- Marketplace integration for verified artwork sales
- Insurance company API for coverage verification
- Multi-signature transfers for high-value pieces

## License

MIT License

## Contributing

Contributions welcome. Please ensure all code passes `clarinet check` before submitting.
