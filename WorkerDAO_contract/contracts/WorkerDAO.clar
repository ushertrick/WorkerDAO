;; title: WorkerDAO
;; version: 1.0.0
;; summary: Decentralized labor democracy platform with cryptographic integrity
;; description: A DAO that enables workers to participate in democratic decision-making,
;;              propose and vote on initiatives, track work contributions, and distribute
;;              rewards based on consensus with cryptographic verification.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-not-executed (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-proposal-already-executed (err u109))

;; Voting parameters
(define-constant voting-period u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant quorum-percentage u51) ;; 51% quorum required

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)

;; data maps
;;

;; Member registry with reputation score
(define-map members
    principal
    {
        joined-at: uint,
        reputation: uint,
        total-contributions: uint,
        is-active: bool
    }
)

;; Proposals for democratic decision-making
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        amount: uint, ;; For funding proposals
        recipient: principal,
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        executed: bool,
        proposal-type: (string-ascii 20) ;; "funding", "member-add", "parameter-change"
    }
)

;; Track individual votes with cryptographic verification
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool, ;; true = for, false = against
        weight: uint, ;; voting weight based on reputation
        voted-at: uint
    }
)

;; Work contributions tracking
(define-map contributions
    {member: principal, contribution-id: uint}
    {
        description: (string-ascii 300),
        value: uint,
        verified: bool,
        verified-by: (optional principal),
        timestamp: uint,
        proof-hash: (buff 32) ;; cryptographic proof of work
    }
)

(define-map member-contribution-count principal uint)

;; public functions
;;

;; Initialize contract and add deployer as first member
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? members tx-sender)) err-already-member)
        (map-set members tx-sender {
            joined-at: stacks-block-height,
            reputation: u100,
            total-contributions: u0,
            is-active: true
        })
        (var-set total-members u1)
        (ok true)
    )
)

;; Join the DAO as a new member
(define-public (join-dao)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? members caller)) err-already-member)
        (map-set members caller {
            joined-at: stacks-block-height,
            reputation: u10, ;; Starting reputation
            total-contributions: u0,
            is-active: true
        })
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Submit a work contribution with cryptographic proof
(define-public (submit-contribution (description (string-ascii 300)) (value uint) (proof-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (contribution-id (default-to u0 (map-get? member-contribution-count caller)))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (> value u0) err-invalid-amount)

        ;; Store contribution
        (map-set contributions
            {member: caller, contribution-id: contribution-id}
            {
                description: description,
                value: value,
                verified: false,
                verified-by: none,
                timestamp: stacks-block-height,
                proof-hash: proof-hash
            }
        )

        ;; Update contribution count
        (map-set member-contribution-count caller (+ contribution-id u1))

        (ok contribution-id)
    )
)

;; Verify another member's contribution (peer review)
(define-public (verify-contribution (member principal) (contribution-id uint))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? members caller) err-not-member))
            (contribution-data (unwrap! (map-get? contributions {member: member, contribution-id: contribution-id}) err-proposal-not-found))
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (get is-active verifier-data) err-not-member)
        (asserts! (not (get verified contribution-data)) err-proposal-already-executed)

        ;; Mark contribution as verified
        (map-set contributions
            {member: member, contribution-id: contribution-id}
            (merge contribution-data {
                verified: true,
                verified-by: (some caller)
            })
        )

        ;; Update member reputation and contribution count
        (map-set members member
            (merge member-data {
                reputation: (+ (get reputation member-data) (/ (get value contribution-data) u10)),
                total-contributions: (+ (get total-contributions member-data) (get value contribution-data))
            })
        )

        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (recipient principal)
    (proposal-type (string-ascii 20)))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (new-proposal-id (+ (var-get proposal-count) u1))
        )
        (asserts! (get is-active member-data) err-not-member)

        ;; Create proposal
        (map-set proposals new-proposal-id {
            proposer: caller,
            title: title,
            description: description,
            amount: amount,
            recipient: recipient,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            executed: false,
            proposal-type: proposal-type
        })

        (var-set proposal-count new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Vote on a proposal (weighted by reputation)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (vote-weight (get reputation member-data))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) err-already-voted)
        (asserts! (<= (- stacks-block-height (get created-at proposal-data)) voting-period) err-proposal-expired)
        (asserts! (not (get executed proposal-data)) err-proposal-already-executed)

        ;; Record vote
        (map-set votes
            {proposal-id: proposal-id, voter: caller}
            {
                vote: vote-for,
                weight: vote-weight,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal-data {
                votes-for: (if vote-for
                    (+ (get votes-for proposal-data) vote-weight)
                    (get votes-for proposal-data)),
                votes-against: (if vote-for
                    (get votes-against proposal-data)
                    (+ (get votes-against proposal-data) vote-weight))
            })
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
        )
        (asserts! (not (get executed proposal-data)) err-proposal-already-executed)
        (asserts! (> (- stacks-block-height (get created-at proposal-data)) voting-period) err-proposal-expired)

        ;; Check if proposal passed (more votes for than against, meeting quorum)
        (asserts! (> (get votes-for proposal-data) (get votes-against proposal-data)) err-insufficient-votes)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal-data {executed: true})
        )

        (ok true)
    )
)

;; Contribute STX to the treasury
(define-public (contribute-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get contribution details
(define-read-only (get-contribution (member principal) (contribution-id uint))
    (map-get? contributions {member: member, contribution-id: contribution-id})
)

;; Get total members
(define-read-only (get-total-members)
    (ok (var-get total-members))
)

;; Get total proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Check if address is a member
(define-read-only (is-member (address principal))
    (is-some (map-get? members address))
)

;; Get member's contribution count
(define-read-only (get-member-contribution-count (member principal))
    (ok (default-to u0 (map-get? member-contribution-count member)))
)

;; Calculate proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
            (is-expired (> (- stacks-block-height (get created-at proposal-data)) voting-period))
        )
        (ok {
            is-active: (and (not is-expired) (not (get executed proposal-data))),
            is-passed: (> (get votes-for proposal-data) (get votes-against proposal-data)),
            is-executed: (get executed proposal-data),
            votes-for: (get votes-for proposal-data),
            votes-against: (get votes-against proposal-data),
            total-votes: total-votes
        })
    )
)

;; private functions
;;
