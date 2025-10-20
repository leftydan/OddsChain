;; title: OddsChain
;; version: 1.0.0
;; summary: A multi-sport betting protocol with dynamic odds and liquidity pools
;; description: OddsChain allows users to create betting markets, provide liquidity,
;;              place bets with dynamic odds, and settle markets based on outcomes.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-market-closed (err u104))
(define-constant err-market-settled (err u105))
(define-constant err-invalid-outcome (err u106))
(define-constant err-market-not-settled (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-unauthorized (err u110))

;; Fee percentage (5% = 500 basis points out of 10000)
(define-constant fee-basis-points u500)
(define-constant basis-point-divisor u10000)

;; data vars
;;
(define-data-var market-nonce uint u0)
(define-data-var bet-nonce uint u0)
(define-data-var protocol-fees uint u0)

;; data maps
;;

;; Sport types: 0=Football, 1=Basketball, 2=Baseball, 3=Soccer, 4=Tennis, etc.
(define-map markets
  { market-id: uint }
  {
    creator: principal,
    sport-type: uint,
    description: (string-ascii 256),
    outcome-count: uint,
    total-liquidity: uint,
    status: (string-ascii 20),  ;; "open", "closed", "settled"
    winning-outcome: (optional uint),
    created-at: uint,
    settlement-time: uint
  }
)

;; Liquidity pools per market
(define-map liquidity-pools
  { market-id: uint, provider: principal }
  {
    amount: uint,
    share-percentage: uint
  }
)

;; Market outcome pools (liquidity allocated to each outcome)
(define-map outcome-pools
  { market-id: uint, outcome: uint }
  { pool-amount: uint }
)

;; Individual bets
(define-map bets
  { bet-id: uint }
  {
    bettor: principal,
    market-id: uint,
    outcome: uint,
    amount: uint,
    odds-at-bet: uint,  ;; Odds multiplied by 1000 (e.g., 2.5x = 2500)
    potential-payout: uint,
    claimed: bool
  }
)

;; Track bets per user per market
(define-map user-market-bets
  { user: principal, market-id: uint }
  { bet-ids: (list 100 uint) }
)

;; public functions
;;

;; Create a new betting market
(define-public (create-market (sport-type uint) (description (string-ascii 256)) (outcome-count uint) (settlement-time uint))
  (let
    (
      (market-id (var-get market-nonce))
      (current-block block-height)
    )
    (asserts! (> outcome-count u1) err-invalid-outcome)
    (asserts! (> settlement-time current-block) err-invalid-amount)

    (map-set markets
      { market-id: market-id }
      {
        creator: tx-sender,
        sport-type: sport-type,
        description: description,
        outcome-count: outcome-count,
        total-liquidity: u0,
        status: "open",
        winning-outcome: none,
        created-at: current-block,
        settlement-time: settlement-time
      }
    )

    ;; Initialize outcome pools
    (map initialize-outcome-pool (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9))

    (var-set market-nonce (+ market-id u1))
    (ok market-id)
  )
)

;; Helper function to initialize outcome pools
(define-private (initialize-outcome-pool (outcome uint))
  (let
    (
      (market-id (- (var-get market-nonce) u1))
    )
    (map-set outcome-pools
      { market-id: market-id, outcome: outcome }
      { pool-amount: u0 }
    )
  )
)

;; Provide liquidity to a market
(define-public (add-liquidity (market-id uint) (amount uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
      (current-liquidity (default-to { amount: u0, share-percentage: u0 }
        (map-get? liquidity-pools { market-id: market-id, provider: tx-sender })))
      (new-amount (+ (get amount current-liquidity) amount))
      (new-total-liquidity (+ (get total-liquidity market) amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq (get status market) "open") err-market-closed)

    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update liquidity pool
    (map-set liquidity-pools
      { market-id: market-id, provider: tx-sender }
      {
        amount: new-amount,
        share-percentage: (/ (* new-amount u10000) new-total-liquidity)
      }
    )

    ;; Update market total liquidity
    (map-set markets
      { market-id: market-id }
      (merge market { total-liquidity: new-total-liquidity })
    )

    (ok new-amount)
  )
)

;; Place a bet on a specific outcome
(define-public (place-bet (market-id uint) (outcome uint) (amount uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
      (bet-id (var-get bet-nonce))
      (outcome-pool (default-to { pool-amount: u0 }
        (map-get? outcome-pools { market-id: market-id, outcome: outcome })))
      (total-liquidity (get total-liquidity market))
      (odds (calculate-odds total-liquidity (get pool-amount outcome-pool) amount))
      (potential-payout (/ (* amount odds) u1000))
      (fee-amount (/ (* amount fee-basis-points) basis-point-divisor))
      (bet-amount (- amount fee-amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq (get status market) "open") err-market-closed)
    (asserts! (< outcome (get outcome-count market)) err-invalid-outcome)
    (asserts! (> total-liquidity u0) err-insufficient-balance)

    ;; Transfer STX from bettor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Collect fees
    (var-set protocol-fees (+ (var-get protocol-fees) fee-amount))

    ;; Create bet record
    (map-set bets
      { bet-id: bet-id }
      {
        bettor: tx-sender,
        market-id: market-id,
        outcome: outcome,
        amount: bet-amount,
        odds-at-bet: odds,
        potential-payout: potential-payout,
        claimed: false
      }
    )

    ;; Update outcome pool
    (map-set outcome-pools
      { market-id: market-id, outcome: outcome }
      { pool-amount: (+ (get pool-amount outcome-pool) bet-amount) }
    )

    ;; Track user's bets for this market
    (let
      (
        (user-bets (default-to { bet-ids: (list) }
          (map-get? user-market-bets { user: tx-sender, market-id: market-id })))
        (updated-bet-ids (unwrap! (as-max-len? (append (get bet-ids user-bets) bet-id) u100) err-invalid-amount))
      )
      (map-set user-market-bets
        { user: tx-sender, market-id: market-id }
        { bet-ids: updated-bet-ids }
      )
    )

    (var-set bet-nonce (+ bet-id u1))
    (ok bet-id)
  )
)

;; Settle a market with the winning outcome (only creator or contract owner)
(define-public (settle-market (market-id uint) (winning-outcome uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get creator market)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status market) "open") err-market-settled)
    (asserts! (< winning-outcome (get outcome-count market)) err-invalid-outcome)

    ;; Update market status and set winning outcome
    (map-set markets
      { market-id: market-id }
      (merge market {
        status: "settled",
        winning-outcome: (some winning-outcome)
      })
    )

    (ok true)
  )
)

;; Claim winnings from a bet
(define-public (claim-winnings (bet-id uint))
  (let
    (
      (bet (unwrap! (map-get? bets { bet-id: bet-id }) err-not-found))
      (market (unwrap! (map-get? markets { market-id: (get market-id bet) }) err-not-found))
      (winning-outcome (unwrap! (get winning-outcome market) err-market-not-settled))
    )
    (asserts! (is-eq tx-sender (get bettor bet)) err-unauthorized)
    (asserts! (not (get claimed bet)) err-already-claimed)
    (asserts! (is-eq (get status market) "settled") err-market-not-settled)
    (asserts! (is-eq (get outcome bet) winning-outcome) err-invalid-outcome)

    ;; Mark bet as claimed
    (map-set bets
      { bet-id: bet-id }
      (merge bet { claimed: true })
    )

    ;; Transfer winnings to bettor
    (try! (as-contract (stx-transfer? (get potential-payout bet) tx-sender (get bettor bet))))

    (ok (get potential-payout bet))
  )
)

;; Withdraw liquidity after market settlement
(define-public (withdraw-liquidity (market-id uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
      (liquidity (unwrap! (map-get? liquidity-pools { market-id: market-id, provider: tx-sender }) err-not-found))
      (share-amount (get amount liquidity))
    )
    (asserts! (is-eq (get status market) "settled") err-market-not-settled)
    (asserts! (> share-amount u0) err-insufficient-balance)

    ;; Remove liquidity record
    (map-delete liquidity-pools { market-id: market-id, provider: tx-sender })

    ;; Transfer liquidity back to provider
    (try! (as-contract (stx-transfer? share-amount tx-sender tx-sender)))

    (ok share-amount)
  )
)

;; Close a market (only creator or owner)
(define-public (close-market (market-id uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get creator market)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status market) "open") err-market-closed)

    (map-set markets
      { market-id: market-id }
      (merge market { status: "closed" })
    )

    (ok true)
  )
)

;; Withdraw protocol fees (only contract owner)
(define-public (withdraw-fees)
  (let
    (
      (fees (var-get protocol-fees))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fees u0) err-insufficient-balance)

    (var-set protocol-fees u0)
    (try! (as-contract (stx-transfer? fees tx-sender contract-owner)))

    (ok fees)
  )
)

;; read only functions
;;

;; Calculate dynamic odds based on liquidity and current bets
(define-read-only (calculate-odds (total-liquidity uint) (outcome-pool uint) (bet-amount uint))
  (if (is-eq total-liquidity u0)
    u2000  ;; Default 2.0x odds if no liquidity
    (let
      (
        (new-pool (+ outcome-pool bet-amount))
        (implied-probability (/ (* new-pool u10000) total-liquidity))
      )
      ;; Odds = 1 / probability, scaled by 1000
      ;; To avoid division issues, we use: odds = (total-liquidity * 1000) / new-pool
      (if (is-eq new-pool u0)
        u2000
        (/ (* total-liquidity u1000) new-pool)
      )
    )
  )
)

;; Get market details
(define-read-only (get-market (market-id uint))
  (ok (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
)

;; Get bet details
(define-read-only (get-bet (bet-id uint))
  (ok (unwrap! (map-get? bets { bet-id: bet-id }) err-not-found))
)

;; Get liquidity pool info for a provider
(define-read-only (get-liquidity-pool (market-id uint) (provider principal))
  (ok (unwrap! (map-get? liquidity-pools { market-id: market-id, provider: provider }) err-not-found))
)

;; Get outcome pool amount
(define-read-only (get-outcome-pool (market-id uint) (outcome uint))
  (ok (unwrap! (map-get? outcome-pools { market-id: market-id, outcome: outcome }) err-not-found))
)

;; Get user's bets for a market
(define-read-only (get-user-market-bets (user principal) (market-id uint))
  (ok (unwrap! (map-get? user-market-bets { user: user, market-id: market-id }) err-not-found))
)

;; Get current market nonce
(define-read-only (get-market-nonce)
  (ok (var-get market-nonce))
)

;; Get current bet nonce
(define-read-only (get-bet-nonce)
  (ok (var-get bet-nonce))
)

;; Get protocol fees collected
(define-read-only (get-protocol-fees)
  (ok (var-get protocol-fees))
)

;; Get current odds for an outcome
(define-read-only (get-current-odds (market-id uint) (outcome uint) (bet-amount uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
      (outcome-pool (default-to { pool-amount: u0 }
        (map-get? outcome-pools { market-id: market-id, outcome: outcome })))
    )
    (ok (calculate-odds (get total-liquidity market) (get pool-amount outcome-pool) bet-amount))
  )
)

;; private functions
;;
