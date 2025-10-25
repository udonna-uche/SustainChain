;; title: SustainChain
;; version: 1.0.0
;; summary: Environmental responsibility protocol with green practice voting
;; description: A decentralized protocol for proposing, voting on, and tracking green environmental practices

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-executed (err u105))
(define-constant err-invalid-amount (err u106))

;; Voting parameters
(define-constant voting-period u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant quorum-percentage u20) ;; 20% quorum required

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var total-registered-voters uint u0)

;; data maps
;; Store green practice proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        practice-category: (string-ascii 50),
        impact-score: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        approved: bool
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; Track voter registration and reputation
(define-map voters
    principal
    {
        registered: bool,
        reputation: uint,
        proposals-created: uint,
        votes-cast: uint
    }
)

;; Track environmental contributions
(define-map contributions
    principal
    {
        total-impact: uint,
        practices-completed: uint,
        last-contribution: uint
    }
)

;; Approved green practices
(define-map approved-practices
    uint
    {
        practice-id: uint,
        completion-count: uint,
        total-impact: uint
    }
)

;; private functions
(define-private (calculate-voting-weight (reputation uint))
    (if (>= reputation u100)
        u3
        (if (>= reputation u50)
            u2
            u1
        )
    )
)

(define-private (has-quorum (votes-for uint) (votes-against uint))
    (let
        (
            (total-votes (+ votes-for votes-against))
            (required-votes (/ (* (var-get total-registered-voters) quorum-percentage) u100))
        )
        (>= total-votes required-votes)
    )
)

;; read only functions
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

(define-read-only (get-voter-info (voter principal))
    (ok (map-get? voters voter))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (get-contribution (contributor principal))
    (ok (map-get? contributions contributor))
)

(define-read-only (get-approved-practice (proposal-id uint))
    (ok (map-get? approved-practices proposal-id))
)

(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        ))
        (ok false)
    )
)

;; public functions
;; Register as a voter in the protocol
(define-public (register-voter)
    (let
        (
            (voter-info (map-get? voters tx-sender))
        )
        (if (is-none voter-info)
            (begin
                (map-set voters tx-sender {
                    registered: true,
                    reputation: u10,
                    proposals-created: u0,
                    votes-cast: u0
                })
                (var-set total-registered-voters (+ (var-get total-registered-voters) u1))
                (ok true)
            )
            (ok false)
        )
    )
)

;; Create a new green practice proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (practice-category (string-ascii 50))
    (impact-score uint)
)
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (voter-info (unwrap! (map-get? voters tx-sender) err-unauthorized))
        )
        (asserts! (get registered voter-info) err-unauthorized)
        (asserts! (> impact-score u0) err-invalid-amount)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            practice-category: practice-category,
            impact-score: impact-score,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height voting-period),
            executed: false,
            approved: false
        })

        (map-set voters tx-sender (merge voter-info {
            proposals-created: (+ (get proposals-created voter-info) u1)
        }))

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a green practice proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-info (unwrap! (map-get? voters tx-sender) err-unauthorized))
            (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
            (vote-weight (calculate-voting-weight (get reputation voter-info)))
        )
        (asserts! (get registered voter-info) err-unauthorized)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-closed)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
            vote: vote-for,
            weight: vote-weight
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id (merge proposal {
            votes-for: (if vote-for
                (+ (get votes-for proposal) vote-weight)
                (get votes-for proposal)
            ),
            votes-against: (if (not vote-for)
                (+ (get votes-against proposal) vote-weight)
                (get votes-against proposal)
            )
        }))

        ;; Update voter stats and reputation
        (map-set voters tx-sender (merge voter-info {
            votes-cast: (+ (get votes-cast voter-info) u1),
            reputation: (+ (get reputation voter-info) u1)
        }))

        (ok true)
    )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-already-executed)

        (let
            (
                (votes-for (get votes-for proposal))
                (votes-against (get votes-against proposal))
                (approved (and
                    (> votes-for votes-against)
                    (has-quorum votes-for votes-against)
                ))
            )
            ;; Mark proposal as executed
            (map-set proposals proposal-id (merge proposal {
                executed: true,
                approved: approved
            }))

            ;; If approved, add to approved practices
            (if approved
                (begin
                    (map-set approved-practices proposal-id {
                        practice-id: proposal-id,
                        completion-count: u0,
                        total-impact: u0
                    })
                    ;; Reward proposer
                    (match (map-get? voters (get proposer proposal))
                        proposer-info
                        (map-set voters (get proposer proposal) (merge proposer-info {
                            reputation: (+ (get reputation proposer-info) u20)
                        }))
                        false
                    )
                )
                false
            )

            (ok approved)
        )
    )
)

;; Record completion of an approved green practice
(define-public (complete-practice (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (approved-practice (unwrap! (map-get? approved-practices proposal-id) err-unauthorized))
            (voter-info (unwrap! (map-get? voters tx-sender) err-unauthorized))
            (contribution-info (default-to
                {total-impact: u0, practices-completed: u0, last-contribution: u0}
                (map-get? contributions tx-sender)
            ))
        )
        (asserts! (get approved proposal) err-unauthorized)
        (asserts! (get registered voter-info) err-unauthorized)

        ;; Update approved practice stats
        (map-set approved-practices proposal-id (merge approved-practice {
            completion-count: (+ (get completion-count approved-practice) u1),
            total-impact: (+ (get total-impact approved-practice) (get impact-score proposal))
        }))

        ;; Update contributor stats
        (map-set contributions tx-sender {
            total-impact: (+ (get total-impact contribution-info) (get impact-score proposal)),
            practices-completed: (+ (get practices-completed contribution-info) u1),
            last-contribution: stacks-block-height
        })

        ;; Reward with reputation
        (map-set voters tx-sender (merge voter-info {
            reputation: (+ (get reputation voter-info) (get impact-score proposal))
        }))

        (ok true)
    )
)

;; Initialize contract (auto-registers contract owner)
(begin
    (map-set voters contract-owner {
        registered: true,
        reputation: u100,
        proposals-created: u0,
        votes-cast: u0
    })
    (var-set total-registered-voters u1)
)
