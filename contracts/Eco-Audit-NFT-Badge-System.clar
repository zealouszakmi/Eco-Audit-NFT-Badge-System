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
(define-constant ERR-CHALLENGE-NOT-FOUND (err u109))
(define-constant ERR-CHALLENGE-EXPIRED (err u110))
(define-constant ERR-CHALLENGE-ALREADY-RESOLVED (err u111))
(define-constant ERR-INVALID-CHALLENGE (err u112))
(define-constant ERR-NOT-BADGE-OWNER (err u113))
(define-constant ERR-BADGE-ALREADY-STAKED (err u114))
(define-constant ERR-BADGE-NOT-STAKED (err u115))
(define-constant ERR-INSUFFICIENT-REWARDS (err u116))
(define-constant ERR-STAKING-LOCKED (err u117))
(define-constant ERR-NOT-APPROVED (err u118))

(define-data-var last-badge-id uint u0)
(define-data-var total-audits uint u0)
(define-data-var last-challenge-id uint u0)
(define-data-var challenge-period uint u1008)
(define-data-var total-staked-badges uint u0)
(define-data-var reward-pool uint u100000)
(define-data-var staking-lock-period uint u144)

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

(define-map company-badge-index
    principal
    { badge-ids: (list 100 uint) }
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

(define-map challenge-records
    uint
    {
        badge-id: uint,
        challenger: principal,
        original-auditor: principal,
        challenge-reason: (string-ascii 500),
        challenged-score: uint,
        proposed-score: uint,
        challenge-date: uint,
        challenge-deadline: uint,
        status: uint,
        resolver: (optional principal),
        final-score: (optional uint),
        resolution-date: (optional uint),
    }
)

(define-map dispute-votes
    {
        challenge-id: uint,
        voter: principal,
    }
    {
        vote: uint,
        vote-weight: uint,
        vote-date: uint,
    }
)

(define-map staked-badges
    uint
    {
        staker: principal,
        stake-date: uint,
        eco-score: uint,
        last-reward-claim: uint,
        total-rewards-earned: uint,
    }
)

(define-map staker-info
    principal
    {
        total-staked: uint,
        total-rewards: uint,
        active-stakes: (list 50 uint),
    }
)

(define-map operator-approvals
    {
        owner: principal,
        operator: principal,
    }
    { approved: bool }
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

(define-read-only (get-company-badge-ids (company principal))
    (map-get? company-badge-index company)
)

(define-read-only (get-badge-type (type-id uint))
    (map-get? badge-types type-id)
)

(define-read-only (get-total-audits)
    (ok (var-get total-audits))
)

(define-read-only (get-challenge-record (challenge-id uint))
    (map-get? challenge-records challenge-id)
)

(define-read-only (get-challenge-vote
        (challenge-id uint)
        (voter principal)
    )
    (map-get? dispute-votes {
        challenge-id: challenge-id,
        voter: voter,
    })
)

(define-read-only (get-challenge-period)
    (ok (var-get challenge-period))
)

(define-read-only (get-last-challenge-id)
    (ok (var-get last-challenge-id))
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

        (add-company-badge company badge-id)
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

(define-private (add-company-badge
        (company principal)
        (badge-id uint)
    )
    (let (
            (existing (map-get? company-badge-index company))
            (empty-index { badge-ids: (list) })
        )
        (let (
                (current-index (default-to empty-index existing))
                (current-badge-ids (get badge-ids current-index))
                (maybe-badge-ids (as-max-len? (append current-badge-ids badge-id) u100))
            )
            (match maybe-badge-ids
                new-badge-ids (begin
                    (map-set company-badge-index company { badge-ids: new-badge-ids })
                    true
                )
                false
            )
        )
    )
)

(define-public (replenish-reward-pool (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set reward-pool (+ (var-get reward-pool) amount))
        (ok true)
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

(define-read-only (get-stake-info (badge-id uint))
    (map-get? staked-badges badge-id)
)

(define-read-only (get-staker-info (staker principal))
    (map-get? staker-info staker)
)

(define-read-only (is-badge-staked (badge-id uint))
    (is-some (map-get? staked-badges badge-id))
)

(define-read-only (get-total-staked-badges)
    (ok (var-get total-staked-badges))
)

(define-read-only (get-reward-pool)
    (ok (var-get reward-pool))
)

(define-read-only (get-staking-lock-period)
    (ok (var-get staking-lock-period))
)

(define-read-only (calculate-staking-reward
        (badge-id uint)
        (current-block uint)
    )
    (match (map-get? staked-badges badge-id)
        stake-info (let (
                (blocks-staked (- current-block (get last-reward-claim stake-info)))
                (eco-score (get eco-score stake-info))
                (base-reward (/ (* eco-score blocks-staked) u1000))
            )
            (if (> eco-score u80)
                (* base-reward u2)
                base-reward
            )
        )
        u0
    )
)

(define-read-only (is-approved-operator
        (owner principal)
        (operator principal)
    )
    (match (map-get? operator-approvals {
        owner: owner,
        operator: operator,
    })
        data (get approved data)
        false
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

(define-public (challenge-audit-result
        (badge-id uint)
        (challenge-reason (string-ascii 500))
        (proposed-score uint)
    )
    (let (
            (badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-TOKEN-NOT-FOUND))
            (audit-record (unwrap! (map-get? audit-records badge-id) ERR-TOKEN-NOT-FOUND))
            (challenge-id (+ (var-get last-challenge-id) u1))
            (current-block burn-block-height)
            (challenge-deadline (+ current-block (var-get challenge-period)))
        )
        (asserts! (is-eq tx-sender (get company badge-info)) ERR-NOT-BADGE-OWNER)
        (asserts! (<= proposed-score u100) ERR-INVALID-SCORE)
        (asserts! (<= (len challenge-reason) u500) ERR-INVALID-CHALLENGE)
        (asserts!
            (< current-block
                (+ (get audit-date audit-record) (var-get challenge-period))
            )
            ERR-CHALLENGE-EXPIRED
        )

        (map-set challenge-records challenge-id {
            badge-id: badge-id,
            challenger: tx-sender,
            original-auditor: (get auditor audit-record),
            challenge-reason: challenge-reason,
            challenged-score: (get eco-score audit-record),
            proposed-score: proposed-score,
            challenge-date: current-block,
            challenge-deadline: challenge-deadline,
            status: u0,
            resolver: none,
            final-score: none,
            resolution-date: none,
        })

        (var-set last-challenge-id challenge-id)
        (ok challenge-id)
    )
)

(define-public (vote-on-challenge
        (challenge-id uint)
        (vote uint)
    )
    (let (
            (challenge-record (unwrap! (map-get? challenge-records challenge-id)
                ERR-CHALLENGE-NOT-FOUND
            ))
            (auditor-info (unwrap! (map-get? auditors tx-sender) ERR-AUDITOR-NOT-FOUND))
            (current-block burn-block-height)
        )
        (asserts! (is-authorized-auditor tx-sender) ERR-UNAUTHORIZED)
        (asserts! (< current-block (get challenge-deadline challenge-record))
            ERR-CHALLENGE-EXPIRED
        )
        (asserts! (is-eq (get status challenge-record) u0)
            ERR-CHALLENGE-ALREADY-RESOLVED
        )
        (asserts! (or (is-eq vote u1) (is-eq vote u2)) ERR-INVALID-CHALLENGE)

        (map-set dispute-votes {
            challenge-id: challenge-id,
            voter: tx-sender,
        } {
            vote: vote,
            vote-weight: (get reputation auditor-info),
            vote-date: current-block,
        })
        (ok true)
    )
)

(define-public (resolve-challenge (challenge-id uint))
    (let (
            (challenge-record (unwrap! (map-get? challenge-records challenge-id)
                ERR-CHALLENGE-NOT-FOUND
            ))
            (current-block burn-block-height)
            (badge-id (get badge-id challenge-record))
            (audit-record (unwrap! (map-get? audit-records badge-id) ERR-TOKEN-NOT-FOUND))
            (badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-TOKEN-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (>= current-block (get challenge-deadline challenge-record))
            ERR-CHALLENGE-EXPIRED
        )
        (asserts! (is-eq (get status challenge-record) u0)
            ERR-CHALLENGE-ALREADY-RESOLVED
        )

        (let (
                (vote-result (calculate-challenge-outcome challenge-id))
                (final-score (if (is-eq vote-result u1)
                    (get proposed-score challenge-record)
                    (get challenged-score challenge-record)
                ))
            )
            (map-set challenge-records challenge-id
                (merge challenge-record {
                    status: vote-result,
                    resolver: (some tx-sender),
                    final-score: (some final-score),
                    resolution-date: (some current-block),
                })
            )

            (if (is-eq vote-result u1)
                (begin
                    (map-set audit-records badge-id
                        (merge audit-record { eco-score: final-score })
                    )
                    (map-set badge-metadata badge-id
                        (merge badge-info {
                            eco-score: final-score,
                            badge-level: (calculate-certification-level final-score),
                        })
                    )
                )
                true
            )
            (ok vote-result)
        )
    )
)

(define-private (calculate-challenge-outcome (challenge-id uint))
    (let ((support-votes (fold count-challenge-votes (list tx-sender) {
            challenge-id: challenge-id,
            support-weight: u0,
            oppose-weight: u0,
        })))
        (if (> (get support-weight support-votes)
                (get oppose-weight support-votes)
            )
            u1
            u2
        )
    )
)

(define-private (count-challenge-votes
        (voter principal)
        (accumulator {
            challenge-id: uint,
            support-weight: uint,
            oppose-weight: uint,
        })
    )
    (match (map-get? dispute-votes {
        challenge-id: (get challenge-id accumulator),
        voter: voter,
    })
        vote-data
        {
            challenge-id: (get challenge-id accumulator),
            support-weight: (if (is-eq (get vote vote-data) u1)
                (+ (get support-weight accumulator) (get vote-weight vote-data))
                (get support-weight accumulator)
            ),
            oppose-weight: (if (is-eq (get vote vote-data) u2)
                (+ (get oppose-weight accumulator) (get vote-weight vote-data))
                (get oppose-weight accumulator)
            ),
        }
        accumulator
    )
)

(define-public (stake-badge (badge-id uint))
    (let (
            (badge-owner (unwrap! (nft-get-owner? eco-audit-badge badge-id)
                ERR-TOKEN-NOT-FOUND
            ))
            (badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-TOKEN-NOT-FOUND))
            (current-block burn-block-height)
        )
        (begin
            (asserts! (is-eq tx-sender badge-owner) ERR-NOT-TOKEN-OWNER)
            (asserts! (is-badge-valid badge-id) ERR-UNAUTHORIZED)
            (asserts! (is-none (map-get? staked-badges badge-id))
                ERR-BADGE-ALREADY-STAKED
            )

            (map-set staked-badges badge-id {
                staker: tx-sender,
                stake-date: current-block,
                eco-score: (get eco-score badge-info),
                last-reward-claim: current-block,
                total-rewards-earned: u0,
            })

            (let ((current-staker-info (default-to {
                    total-staked: u0,
                    total-rewards: u0,
                    active-stakes: (list),
                }
                    (map-get? staker-info tx-sender)
                )))
                (map-set staker-info tx-sender {
                    total-staked: (+ (get total-staked current-staker-info) u1),
                    total-rewards: (get total-rewards current-staker-info),
                    active-stakes: (unwrap!
                        (as-max-len?
                            (append (get active-stakes current-staker-info)
                                badge-id
                            )
                            u50
                        )
                        ERR-UNAUTHORIZED
                    ),
                })
            )

            (var-set total-staked-badges (+ (var-get total-staked-badges) u1))
            (ok true)
        )
    )
)

(define-public (unstake-badge (badge-id uint))
    (let (
            (stake-info (unwrap! (map-get? staked-badges badge-id) ERR-BADGE-NOT-STAKED))
            (current-block burn-block-height)
            (lock-period (var-get staking-lock-period))
        )
        (begin
            (asserts! (is-eq tx-sender (get staker stake-info))
                ERR-NOT-TOKEN-OWNER
            )
            (asserts!
                (>= current-block (+ (get stake-date stake-info) lock-period))
                ERR-STAKING-LOCKED
            )

            (let ((current-staker-info (unwrap! (map-get? staker-info tx-sender) ERR-AUDITOR-NOT-FOUND)))
                (map-set staker-info tx-sender {
                    total-staked: (- (get total-staked current-staker-info) u1),
                    total-rewards: (get total-rewards current-staker-info),
                    active-stakes: (list),
                })
            )

            (map-delete staked-badges badge-id)
            (var-set total-staked-badges (- (var-get total-staked-badges) u1))
            (ok true)
        )
    )
)

(define-public (claim-staking-rewards (badge-id uint))
    (let (
            (stake-info (unwrap! (map-get? staked-badges badge-id) ERR-BADGE-NOT-STAKED))
            (current-block burn-block-height)
            (rewards (calculate-staking-reward badge-id current-block))
        )
        (begin
            (asserts! (is-eq tx-sender (get staker stake-info))
                ERR-NOT-TOKEN-OWNER
            )
            (asserts! (> rewards u0) ERR-INSUFFICIENT-REWARDS)
            (asserts! (>= (var-get reward-pool) rewards) ERR-INSUFFICIENT-REWARDS)

            (map-set staked-badges badge-id
                (merge stake-info {
                    last-reward-claim: current-block,
                    total-rewards-earned: (+ (get total-rewards-earned stake-info) rewards),
                })
            )

            (let ((current-staker-info (unwrap! (map-get? staker-info tx-sender) ERR-AUDITOR-NOT-FOUND)))
                (map-set staker-info tx-sender
                    (merge current-staker-info { total-rewards: (+ (get total-rewards current-staker-info) rewards) })
                )
            )

            (var-set reward-pool (- (var-get reward-pool) rewards))
            (ok rewards)
        )
    )
)

(define-public (set-operator-approval
        (operator principal)
        (approved bool)
    )
    (begin
        (map-set operator-approvals {
            owner: tx-sender,
            operator: operator,
        } { approved: approved }
        )
        (ok approved)
    )
)

(define-public (operator-transfer
        (token-id uint)
        (owner principal)
        (recipient principal)
    )
    (let ((owner-of (unwrap! (nft-get-owner? eco-audit-badge token-id) ERR-TOKEN-NOT-FOUND)))
        (begin
            (asserts! (is-eq owner-of owner) ERR-NOT-TOKEN-OWNER)
            (asserts!
                (or (is-eq tx-sender owner) (is-approved-operator owner tx-sender))
                ERR-NOT-APPROVED
            )
            (nft-transfer? eco-audit-badge token-id owner recipient)
        )
    )
)
