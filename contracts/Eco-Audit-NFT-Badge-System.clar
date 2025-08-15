;; Eco-Audit-NFT-Badge-System
;; A decentralized system for issuing and managing environmental audit NFT badges

(define-non-fungible-token eco-audit-badge uint)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-TOKEN-NOT-FOUND (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-ALREADY-AUDITED (err u104))
(define-constant ERR-INVALID-SCORE (err u105))
(define-constant ERR-AUDITOR-NOT-FOUND (err u106))
(define-constant ERR-INVALID-BADGE-TYPE (err u107))
(define-constant ERR-INSUFFICIENT-SCORE (err u108))

(define-data-var last-badge-id uint u0)
(define-data-var total-audits uint u0)

(define-map auditors
    principal
    {
        authorized: bool,
        total-audits: uint,
        reputation: uint,
    }
)

(define-map audit-records
    uint
    {
        company: principal,
        auditor: principal,
        audit-date: uint,
        eco-score: uint,
        audit-type: (string-ascii 50),
        verified: bool,
        badge-type: uint,
    }
)

(define-map badge-metadata
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        image-uri: (string-ascii 200),
        eco-score: uint,
        badge-level: uint,
        issue-date: uint,
        expiry-date: uint,
        company: principal,
        auditor: principal,
    }
)

(define-map company-stats
    principal
    {
        total-badges: uint,
        highest-score: uint,
        last-audit: uint,
        certification-level: uint,
    }
)

(define-map badge-types
    uint
    {
        name: (string-ascii 50),
        min-score: uint,
        validity-period: uint,
        active: bool,
    }
)

(define-read-only (get-last-token-id)
    (ok (var-get last-badge-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (some (get image-uri
        (unwrap! (map-get? badge-metadata token-id) (err ERR-TOKEN-NOT-FOUND))
    )))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? eco-audit-badge token-id))
)

(define-read-only (get-badge-details (badge-id uint))
    (map-get? badge-metadata badge-id)
)

(define-read-only (get-audit-record (badge-id uint))
    (map-get? audit-records badge-id)
)

(define-read-only (get-auditor-info (auditor principal))
    (map-get? auditors auditor)
)

(define-read-only (get-company-stats (company principal))
    (map-get? company-stats company)
)

(define-read-only (get-badge-type (type-id uint))
    (map-get? badge-types type-id)
)

(define-read-only (get-total-audits)
    (ok (var-get total-audits))
)

(define-read-only (is-authorized-auditor (auditor principal))
    (match (map-get? auditors auditor)
        auditor-data (get authorized auditor-data)
        false
    )
)

(define-read-only (calculate-certification-level (eco-score uint))
    (if (>= eco-score u90)
        u5
        (if (>= eco-score u80)
            u4
            (if (>= eco-score u70)
                u3
                (if (>= eco-score u60)
                    u2
                    u1
                )
            )
        )
    )
)

(define-public (transfer
        (token-id uint)
        (sender principal)
        (recipient principal)
    )
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
        (nft-transfer? eco-audit-badge token-id sender recipient)
    )
)

(define-public (authorize-auditor (auditor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set auditors auditor {
            authorized: true,
            total-audits: u0,
            reputation: u100,
        })
        (ok true)
    )
)

(define-public (revoke-auditor (auditor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set auditors auditor {
            authorized: false,
            total-audits: u0,
            reputation: u0,
        })
        (ok true)
    )
)

(define-public (create-badge-type
        (type-id uint)
        (name (string-ascii 50))
        (min-score uint)
        (validity-period uint)
    )
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set badge-types type-id {
            name: name,
            min-score: min-score,
            validity-period: validity-period,
            active: true,
        })
        (ok true)
    )
)

(define-public (conduct-audit
        (company principal)
        (eco-score uint)
        (audit-type (string-ascii 50))
        (badge-type uint)
    )
    (let (
            (auditor tx-sender)
            (badge-id (+ (var-get last-badge-id) u1))
            (audit-date burn-block-height)
            (badge-type-info (unwrap! (map-get? badge-types badge-type) ERR-INVALID-BADGE-TYPE))
        )
        (asserts! (is-authorized-auditor auditor) ERR-UNAUTHORIZED)
        (asserts! (<= eco-score u100) ERR-INVALID-SCORE)
        (asserts! (>= eco-score (get min-score badge-type-info))
            ERR-INSUFFICIENT-SCORE
        )
        (asserts! (get active badge-type-info) ERR-INVALID-BADGE-TYPE)

        (try! (nft-mint? eco-audit-badge badge-id company))

        (map-set audit-records badge-id {
            company: company,
            auditor: auditor,
            audit-date: audit-date,
            eco-score: eco-score,
            audit-type: audit-type,
            verified: false,
            badge-type: badge-type,
        })

        (map-set badge-metadata badge-id {
            name: (get name badge-type-info),
            description: "Environmental audit certification badge",
            image-uri: "https://eco-audit.com/badges/",
            eco-score: eco-score,
            badge-level: (calculate-certification-level eco-score),
            issue-date: audit-date,
            expiry-date: (+ audit-date (get validity-period badge-type-info)),
            company: company,
            auditor: auditor,
        })

        (update-auditor-stats auditor)
        (update-company-stats company eco-score audit-date)
        (var-set last-badge-id badge-id)
        (var-set total-audits (+ (var-get total-audits) u1))
        (ok badge-id)
    )
)

(define-public (verify-audit (badge-id uint))
    (let ((audit-record (unwrap! (map-get? audit-records badge-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set audit-records badge-id (merge audit-record { verified: true }))
        (ok true)
    )
)

(define-public (update-badge-uri
        (badge-id uint)
        (new-uri (string-ascii 200))
    )
    (let ((badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set badge-metadata badge-id
            (merge badge-info { image-uri: new-uri })
        )
        (ok true)
    )
)

(define-private (update-auditor-stats (auditor principal))
    (let ((current-stats (default-to {
            authorized: true,
            total-audits: u0,
            reputation: u100,
        }
            (map-get? auditors auditor)
        )))
        (map-set auditors auditor
            (merge current-stats {
                total-audits: (+ (get total-audits current-stats) u1),
                reputation: (if (< (+ (get reputation current-stats) u1) u1000)
                    (+ (get reputation current-stats) u1)
                    u1000
                ),
            })
        )
    )
)

(define-private (update-company-stats
        (company principal)
        (eco-score uint)
        (audit-date uint)
    )
    (let ((current-stats (default-to {
            total-badges: u0,
            highest-score: u0,
            last-audit: u0,
            certification-level: u1,
        }
            (map-get? company-stats company)
        )))
        (map-set company-stats company {
            total-badges: (+ (get total-badges current-stats) u1),
            highest-score: (if (> eco-score (get highest-score current-stats))
                eco-score
                (get highest-score current-stats)
            ),
            last-audit: audit-date,
            certification-level: (calculate-certification-level (if (> eco-score (get highest-score current-stats))
                eco-score
                (get highest-score current-stats)
            )),
        })
    )
)

(define-public (burn-expired-badge (badge-id uint))
    (let (
            (badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-TOKEN-NOT-FOUND))
            (current-block burn-block-height)
        )
        (asserts! (is-eq tx-sender (get company badge-info)) ERR-NOT-TOKEN-OWNER)
        (asserts! (> current-block (get expiry-date badge-info)) ERR-UNAUTHORIZED)
        (try! (nft-burn? eco-audit-badge badge-id (get company badge-info)))
        (map-delete badge-metadata badge-id)
        (map-delete audit-records badge-id)
        (ok true)
    )
)

(define-read-only (is-badge-valid (badge-id uint))
    (match (map-get? badge-metadata badge-id)
        badge-info (< burn-block-height (get expiry-date badge-info))
        false
    )
)

(define-read-only (get-company-certification-level (company principal))
    (match (map-get? company-stats company)
        stats (get certification-level stats)
        u0
    )
)

(define-public (renew-badge
        (old-badge-id uint)
        (new-eco-score uint)
    )
    (let (
            (old-badge (unwrap! (map-get? badge-metadata old-badge-id) ERR-TOKEN-NOT-FOUND))
            (old-audit (unwrap! (map-get? audit-records old-badge-id) ERR-TOKEN-NOT-FOUND))
            (company (get company old-badge))
        )
        (asserts! (is-authorized-auditor tx-sender) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get auditor old-audit) tx-sender) ERR-UNAUTHORIZED)
        (asserts! (not (is-badge-valid old-badge-id)) ERR-UNAUTHORIZED)
        (conduct-audit company new-eco-score (get audit-type old-audit)
            (get badge-type old-audit)
        )
    )
)
