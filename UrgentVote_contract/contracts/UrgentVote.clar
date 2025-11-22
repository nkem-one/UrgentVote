;; title: UrgentVote
;; version: 1.0.0
;; summary: Time-sensitive voting platform for urgent community decisions
;; description: Emergency voting system with compressed voting windows and oracle-verified crisis legitimacy

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-VOTE-NOT-FOUND (err u102))
(define-constant ERR-VOTE-EXPIRED (err u103))
(define-constant ERR-VOTE-NOT-STARTED (err u104))
(define-constant ERR-INVALID-DURATION (err u105))
(define-constant ERR-VOTE-STILL-ACTIVE (err u106))
(define-constant ERR-NOT-ORACLE (err u107))
(define-constant ERR-CRISIS-NOT-VERIFIED (err u108))
(define-constant ERR-INVALID-SEVERITY (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Crisis severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Voting window durations based on severity (in blocks)
(define-constant WINDOW-CRITICAL u144)    ;; ~24 hours
(define-constant WINDOW-HIGH u288)        ;; ~48 hours
(define-constant WINDOW-MEDIUM u720)      ;; ~5 days
(define-constant WINDOW-LOW u1440)        ;; ~10 days

;; Data Variables
(define-data-var vote-nonce uint u0)
(define-data-var oracle-address principal CONTRACT-OWNER)

;; Data Maps

;; Vote structure
(define-map votes
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        severity: uint,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        total-voters: uint,
        executed: bool,
        oracle-verified: bool
    }
)

;; Track individual votes
(define-map vote-records
    { vote-id: uint, voter: principal }
    { vote: bool }  ;; true = yes, false = no
)

;; Crisis verification by oracle
(define-map crisis-verifications
    uint
    {
        verified: bool,
        timestamp: uint,
        verifier: principal,
        notes: (string-utf8 512)
    }
)

;; Voter participation tracking
(define-map voter-history
    principal
    { total-votes: uint, last-vote-block: uint }
)

;; Public Functions

;; Set oracle address (only contract owner)
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (var-set oracle-address new-oracle))
    )
)

;; Create urgent vote proposal
(define-public (create-vote
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (severity uint))
    (let
        (
            (vote-id (var-get vote-nonce))
            (voting-window (get-voting-window severity))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-window))
        )
        ;; Validate severity level
        (asserts! (and (>= severity SEVERITY-LOW) (<= severity SEVERITY-CRITICAL)) ERR-INVALID-SEVERITY)

        ;; Create the vote
        (map-set votes vote-id {
            proposer: tx-sender,
            title: title,
            description: description,
            severity: severity,
            start-block: start-block,
            end-block: end-block,
            yes-votes: u0,
            no-votes: u0,
            total-voters: u0,
            executed: false,
            oracle-verified: false
        })

        ;; Increment nonce
        (var-set vote-nonce (+ vote-id u1))

        (ok vote-id)
    )
)

;; Oracle verifies crisis legitimacy
(define-public (verify-crisis
    (vote-id uint)
    (verified bool)
    (notes (string-utf8 512)))
    (let
        (
            (vote-data (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
        )
        ;; Only oracle can verify
        (asserts! (is-eq tx-sender (var-get oracle-address)) ERR-NOT-ORACLE)

        ;; Record verification
        (map-set crisis-verifications vote-id {
            verified: verified,
            timestamp: stacks-block-height,
            verifier: tx-sender,
            notes: notes
        })

        ;; Update vote with verification status
        (map-set votes vote-id (merge vote-data { oracle-verified: verified }))

        (ok true)
    )
)

;; Cast vote on proposal
(define-public (cast-vote (vote-id uint) (vote-yes bool))
    (let
        (
            (vote-data (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
            (voter-key { vote-id: vote-id, voter: tx-sender })
        )
        ;; Check if vote is active
        (asserts! (>= stacks-block-height (get start-block vote-data)) ERR-VOTE-NOT-STARTED)
        (asserts! (<= stacks-block-height (get end-block vote-data)) ERR-VOTE-EXPIRED)

        ;; Check if crisis is verified for high/critical severity
        (asserts!
            (or
                (< (get severity vote-data) SEVERITY-HIGH)
                (get oracle-verified vote-data)
            )
            ERR-CRISIS-NOT-VERIFIED
        )

        ;; Check if already voted
        (asserts! (is-none (map-get? vote-records voter-key)) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set vote-records voter-key { vote: vote-yes })

        ;; Update vote counts
        (if vote-yes
            (map-set votes vote-id (merge vote-data {
                yes-votes: (+ (get yes-votes vote-data) u1),
                total-voters: (+ (get total-voters vote-data) u1)
            }))
            (map-set votes vote-id (merge vote-data {
                no-votes: (+ (get no-votes vote-data) u1),
                total-voters: (+ (get total-voters vote-data) u1)
            }))
        )

        ;; Update voter history
        (update-voter-history tx-sender)

        (ok true)
    )
)

;; Execute vote results (after voting ends)
(define-public (execute-vote (vote-id uint))
    (let
        (
            (vote-data (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
        )
        ;; Check if voting has ended
        (asserts! (> stacks-block-height (get end-block vote-data)) ERR-VOTE-STILL-ACTIVE)

        ;; Check if not already executed
        (asserts! (not (get executed vote-data)) ERR-NOT-AUTHORIZED)

        ;; Mark as executed
        (map-set votes vote-id (merge vote-data { executed: true }))

        ;; Return result
        (ok {
            vote-id: vote-id,
            passed: (> (get yes-votes vote-data) (get no-votes vote-data)),
            yes-votes: (get yes-votes vote-data),
            no-votes: (get no-votes vote-data),
            total-voters: (get total-voters vote-data)
        })
    )
)

;; Read-only functions

;; Get vote details
(define-read-only (get-vote-info (vote-id uint))
    (ok (map-get? votes vote-id))
)

;; Get voter's vote on specific proposal
(define-read-only (get-voter-vote (vote-id uint) (voter principal))
    (ok (map-get? vote-records { vote-id: vote-id, voter: voter }))
)

;; Get crisis verification status
(define-read-only (get-verification-info (vote-id uint))
    (ok (map-get? crisis-verifications vote-id))
)

;; Check if vote is active
(define-read-only (is-vote-active (vote-id uint))
    (match (map-get? votes vote-id)
        vote-data (ok (and
            (>= stacks-block-height (get start-block vote-data))
            (<= stacks-block-height (get end-block vote-data))
        ))
        (ok false)
    )
)

;; Get vote results
(define-read-only (get-vote-results (vote-id uint))
    (match (map-get? votes vote-id)
        vote-data (ok {
            yes-votes: (get yes-votes vote-data),
            no-votes: (get no-votes vote-data),
            total-voters: (get total-voters vote-data),
            passed: (> (get yes-votes vote-data) (get no-votes vote-data)),
            executed: (get executed vote-data)
        })
        ERR-VOTE-NOT-FOUND
    )
)

;; Get voter participation history
(define-read-only (get-voter-history (voter principal))
    (ok (map-get? voter-history voter))
)

;; Get current vote nonce
(define-read-only (get-current-nonce)
    (ok (var-get vote-nonce))
)

;; Get oracle address
(define-read-only (get-oracle)
    (ok (var-get oracle-address))
)

;; Get time remaining for vote (in blocks)
(define-read-only (get-time-remaining (vote-id uint))
    (match (map-get? votes vote-id)
        vote-data
            (if (<= stacks-block-height (get end-block vote-data))
                (ok (- (get end-block vote-data) stacks-block-height))
                (ok u0)
            )
        ERR-VOTE-NOT-FOUND
    )
)

;; Private Functions

;; Get voting window based on severity
(define-private (get-voting-window (severity uint))
    (if (is-eq severity SEVERITY-CRITICAL)
        WINDOW-CRITICAL
        (if (is-eq severity SEVERITY-HIGH)
            WINDOW-HIGH
            (if (is-eq severity SEVERITY-MEDIUM)
                WINDOW-MEDIUM
                WINDOW-LOW
            )
        )
    )
)

;; Update voter participation history
(define-private (update-voter-history (voter principal))
    (match (map-get? voter-history voter)
        existing-history
            (map-set voter-history voter {
                total-votes: (+ (get total-votes existing-history) u1),
                last-vote-block: stacks-block-height
            })
        ;; First time voter
        (map-set voter-history voter {
            total-votes: u1,
            last-vote-block: stacks-block-height
        })
    )
)
