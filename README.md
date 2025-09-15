# 🌍 Eco-Audit NFT Badge System

A decentralized environmental audit certification system built on Stacks blockchain that issues NFT badges for verified eco-friendly audits.

## 🚀 Features

- 🏆 **NFT Badge Issuance**: Mint unique environmental audit badges as NFTs
- 👨‍💼 **Auditor Management**: Authorize and manage certified environmental auditors
- 📊 **Eco-Score Tracking**: Record and track environmental performance scores
- ⏰ **Time-based Validity**: Badges with configurable expiry dates
- 🔄 **Badge Renewal**: Renew expired badges with updated scores
- 📈 **Company Statistics**: Track company environmental performance over time
- ✅ **Audit Verification**: Official verification system for audit records
- 🏅 **Certification Levels**: Multiple badge types and certification levels

## 📋 Contract Overview

The smart contract manages the complete lifecycle of environmental audit badges:

### Core Components

- **NFT Badges**: Each audit results in a unique NFT badge
- **Auditors**: Authorized professionals who conduct environmental audits
- **Badge Types**: Different categories of environmental certifications
- **Company Stats**: Historical performance tracking for audited companies
- **Audit Records**: Immutable record of all conducted audits

## 🛠 Usage Instructions

### For Contract Owners

#### 1. Authorize Auditors
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System authorize-auditor 'SP1EXAMPLE...)
```

#### 2. Create Badge Types
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System create-badge-type u1 "Carbon Neutral" u80 u52560)
```

#### 3. Verify Audits
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System verify-audit u1)
```

### For Authorized Auditors

#### Conduct Environmental Audit
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System conduct-audit 'SP1COMPANY... u85 "Carbon Footprint Assessment" u1)
```

#### Renew Expired Badge
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System renew-badge u1 u90)
```

### For Badge Holders (Companies)

#### Transfer Badge
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System transfer u1 tx-sender 'SP1RECIPIENT...)
```

#### Burn Expired Badge
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System burn-expired-badge u1)
```

## 📖 Read-Only Functions

### Get Badge Information
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System get-badge-details u1)
(contract-call? .Eco-Audit-NFT-Badge-System get-audit-record u1)
(contract-call? .Eco-Audit-NFT-Badge-System is-badge-valid u1)
```

### Company Analytics
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System get-company-stats 'SP1COMPANY...)
(contract-call? .Eco-Audit-NFT-Badge-System get-company-certification-level 'SP1COMPANY...)
```

### Auditor Information
```clarity
(contract-call? .Eco-Audit-NFT-Badge-System get-auditor-info 'SP1AUDITOR...)
(contract-call? .Eco-Audit-NFT-Badge-System is-authorized-auditor 'SP1AUDITOR...)
```

## 🏅 Certification Levels

The system automatically assigns certification levels based on eco-scores:

- 🥇 **Level 5**: 90+ points (Platinum)
- 🥈 **Level 4**: 80-89 points (Gold)
- 🥉 **Level 3**: 70-79 points (Silver)
- 🏆 **Level 2**: 60-69 points (Bronze)
- 📋 **Level 1**: Below 60 points (Basic)

## 🔧 Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js for testing

### Installation
```bash
git clone https://github.com/username/Eco-Audit-NFT-Badge-System
cd Eco-Audit-NFT-Badge-System
clarinet check
```

### Testing
```bash
npm install
npm test
```

## 📊 Contract Statistics

- **✅ Compilation Status**: Passing
- **📏 Contract Size**: 150+ lines
- **🔒 Security**: Input validation and access controls
- **⚡ Gas Optimized**: Efficient storage patterns

## 🌟 Example Workflow

1. **Setup**: Contract owner authorizes environmental auditors
2. **Audit**: Auditor conducts assessment and records eco-score
3. **Badge**: System mints NFT badge based on score and requirements
4. **Verify**: Owner verifies audit for official recognition
5. **Track**: Company statistics updated with new certification
6. **Renew**: Badge can be renewed before expiry with new audit

## 📄 License

MIT License - Feel free to use for environmental good! 🌱

## 🤝 Contributing

Contributions welcome! Please ensure all changes maintain environmental focus and pass clarinet check.

---

*Making the world greener, one verified audit at a time* 🌿
