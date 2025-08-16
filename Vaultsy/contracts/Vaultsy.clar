;; Vaultsy - A Treasure Accumulation Contract
;; This contract allows users to hoard STX treasures and earn rewards with ancient dragon powers

;; Error codes
(define-constant ERR-NOT-THE-DRAGON-LORD (err u100))
(define-constant ERR-INSUFFICIENT-TREASURE (err u101))
(define-constant ERR-NO-HOARD-FOUND (err u102))
(define-constant ERR-EMPTY-COFFERS (err u103))
(define-constant ERR-DRAGON-SLUMBERS (err u104))
(define-constant ERR-LAIR-SEALED (err u105))

;; Contract constants
(define-constant DRAGON-LORD tx-sender)
(define-constant MIN-TREASURE-AMOUNT u1000000) ;; 1 STX minimum treasure
(define-constant MOON-CYCLES-PER-DAY u144) ;; Approximately 144 cycles per day
(define-constant ANCIENT-POWER-THRESHOLD u21600) ;; 150 days to awaken ancient powers
(define-constant ANCIENT-POWER-MULTIPLIER u200) ;; 2x multiplier (200/100)
(define-constant BASE-TREASURE-GROWTH-RATE u5) ;; 5% annual base rate

;; Data variables
(define-data-var lair-sealed bool false)
(define-data-var total-hoarded uint u0)
(define-data-var treasure-vault uint u0)

;; Data maps
(define-map treasure-hoards
  { hoarder: principal }
  {
    treasure-amount: uint,
    hoard-start-cycle: uint,
    last-tribute-cycle: uint,
    total-tributes: uint
  }
)

(define-map ancient-power-status
  { hoarder: principal }
  {
    has-ancient-power: bool,
    power-awakening-cycle: uint,
    days-of-hoarding: uint
  }
)

;; Read-only functions

;; Get hoard information for a treasure keeper
(define-read-only (get-hoard-info (hoarder principal))
  (map-get? treasure-hoards { hoarder: hoarder })
)

;; Get ancient power status for a hoarder
(define-read-only (get-ancient-power-status (hoarder principal))
  (map-get? ancient-power-status { hoarder: hoarder })
)

;; Calculate pending tributes for a hoarder
(define-read-only (calculate-pending-tributes (hoarder principal))
  (match (map-get? treasure-hoards { hoarder: hoarder })
    hoard-data
    (let
      (
        (cycles-hoarded (- stacks-block-height (get last-tribute-cycle hoard-data)))
        (base-tribute (/ (* (get treasure-amount hoard-data) BASE-TREASURE-GROWTH-RATE cycles-hoarded) (* u365 MOON-CYCLES-PER-DAY u100)))
        (has-ancient-powers (default-to false (get has-ancient-power (map-get? ancient-power-status { hoarder: hoarder }))))
        (power-multiplier (if has-ancient-powers ANCIENT-POWER-MULTIPLIER u100))
      )
      (ok (/ (* base-tribute power-multiplier) u100))
    )
    (ok u0)
  )
)

;; Get total hoarded treasure
(define-read-only (get-total-hoarded)
  (var-get total-hoarded)
)

;; Get treasure vault balance
(define-read-only (get-treasure-vault)
  (var-get treasure-vault)
)

;; Check if lair is sealed
(define-read-only (is-lair-sealed)
  (var-get lair-sealed)
)

;; Private functions

;; Update ancient power status based on hoarding duration
(define-private (update-ancient-power-status (hoarder principal))
  (match (map-get? treasure-hoards { hoarder: hoarder })
    hoard-data
    (let
      (
        (hoarding-duration (- stacks-block-height (get hoard-start-cycle hoard-data)))
        (current-power (default-to 
          { has-ancient-power: false, power-awakening-cycle: u0, days-of-hoarding: u0 }
          (map-get? ancient-power-status { hoarder: hoarder })
        ))
      )
      (if (>= hoarding-duration ANCIENT-POWER-THRESHOLD)
        (map-set ancient-power-status 
          { hoarder: hoarder }
          {
            has-ancient-power: true,
            power-awakening-cycle: (if (get has-ancient-power current-power) 
              (get power-awakening-cycle current-power) 
              stacks-block-height),
            days-of-hoarding: (/ hoarding-duration MOON-CYCLES-PER-DAY)
          }
        )
        (map-set ancient-power-status 
          { hoarder: hoarder }
          {
            has-ancient-power: false,
            power-awakening-cycle: u0,
            days-of-hoarding: (/ hoarding-duration MOON-CYCLES-PER-DAY)
          }
        )
      )
      true
    )
    false
  )
)

;; Public functions

;; Hoard STX treasures
(define-public (hoard-treasure (amount uint))
  (begin
    (asserts! (not (var-get lair-sealed)) ERR-LAIR-SEALED)
    (asserts! (>= amount MIN-TREASURE-AMOUNT) ERR-INSUFFICIENT-TREASURE)
    (asserts! (>= (stx-get-balance tx-sender) amount) ERR-EMPTY-COFFERS)
    
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (let
        (
          (existing-hoard (map-get? treasure-hoards { hoarder: tx-sender }))
        )
        (match existing-hoard
          current-hoard
          ;; Update existing hoard
          (begin
            (map-set treasure-hoards
              { hoarder: tx-sender }
              {
                treasure-amount: (+ (get treasure-amount current-hoard) amount),
                hoard-start-cycle: (get hoard-start-cycle current-hoard),
                last-tribute-cycle: stacks-block-height,
                total-tributes: (get total-tributes current-hoard)
              }
            )
            (var-set total-hoarded (+ (var-get total-hoarded) amount))
            (update-ancient-power-status tx-sender)
            (ok true)
          )
          ;; Create new hoard
          (begin
            (map-set treasure-hoards
              { hoarder: tx-sender }
              {
                treasure-amount: amount,
                hoard-start-cycle: stacks-block-height,
                last-tribute-cycle: stacks-block-height,
                total-tributes: u0
              }
            )
            (map-set ancient-power-status
              { hoarder: tx-sender }
              {
                has-ancient-power: false,
                power-awakening-cycle: u0,
                days-of-hoarding: u0
              }
            )
            (var-set total-hoarded (+ (var-get total-hoarded) amount))
            (ok true)
          )
        )
      )
      error ERR-EMPTY-COFFERS
    )
  )
)

;; Claim tributes
(define-public (claim-tributes)
  (begin
    (asserts! (not (var-get lair-sealed)) ERR-LAIR-SEALED)
    
    (match (map-get? treasure-hoards { hoarder: tx-sender })
      hoard-data
      (let
        (
          (pending-tributes (unwrap! (calculate-pending-tributes tx-sender) ERR-INSUFFICIENT-TREASURE))
        )
        (asserts! (> pending-tributes u0) ERR-INSUFFICIENT-TREASURE)
        (asserts! (>= (var-get treasure-vault) pending-tributes) ERR-EMPTY-COFFERS)
        
        (match (as-contract (stx-transfer? pending-tributes tx-sender tx-sender))
          success
          (begin
            (map-set treasure-hoards
              { hoarder: tx-sender }
              (merge hoard-data 
                {
                  last-tribute-cycle: stacks-block-height,
                  total-tributes: (+ (get total-tributes hoard-data) pending-tributes)
                }
              )
            )
            (var-set treasure-vault (- (var-get treasure-vault) pending-tributes))
            (update-ancient-power-status tx-sender)
            (ok pending-tributes)
          )
          error ERR-EMPTY-COFFERS
        )
      )
      ERR-NO-HOARD-FOUND
    )
  )
)

;; Release treasures from hoard
(define-public (release-treasure (amount uint))
  (begin
    (asserts! (not (var-get lair-sealed)) ERR-LAIR-SEALED)
    (asserts! (> amount u0) ERR-INSUFFICIENT-TREASURE)
    
    (match (map-get? treasure-hoards { hoarder: tx-sender })
      hoard-data
      (begin
        (asserts! (>= (get treasure-amount hoard-data) amount) ERR-EMPTY-COFFERS)
        
        ;; Claim any pending tributes first
        (try! (claim-tributes))
        
        (let
          (
            (remaining-treasure (- (get treasure-amount hoard-data) amount))
          )
          (if (is-eq remaining-treasure u0)
            ;; Remove hoard completely
            (begin
              (map-delete treasure-hoards { hoarder: tx-sender })
              (map-delete ancient-power-status { hoarder: tx-sender })
            )
            ;; Update hoard with remaining treasure
            (map-set treasure-hoards
              { hoarder: tx-sender }
              (merge hoard-data { treasure-amount: remaining-treasure })
            )
          )
          
          (match (as-contract (stx-transfer? amount tx-sender tx-sender))
            success
            (begin
              (var-set total-hoarded (- (var-get total-hoarded) amount))
              (ok amount)
            )
            error ERR-EMPTY-COFFERS
          )
        )
      )
      ERR-NO-HOARD-FOUND
    )
  )
)

;; Emergency treasure escape (forfeits tributes)
(define-public (emergency-treasure-escape)
  (begin
    (match (map-get? treasure-hoards { hoarder: tx-sender })
      hoard-data
      (let
        (
          (hoarded-treasure (get treasure-amount hoard-data))
        )
        (map-delete treasure-hoards { hoarder: tx-sender })
        (map-delete ancient-power-status { hoarder: tx-sender })
        
        (match (as-contract (stx-transfer? hoarded-treasure tx-sender tx-sender))
          success
          (begin
            (var-set total-hoarded (- (var-get total-hoarded) hoarded-treasure))
            (ok hoarded-treasure)
          )
          error ERR-EMPTY-COFFERS
        )
      )
      ERR-NO-HOARD-FOUND
    )
  )
)

;; Dragon Lord functions

;; Add treasure to the vault
(define-public (add-treasure-to-vault (amount uint))
  (begin
    (asserts! (is-eq tx-sender DRAGON-LORD) ERR-NOT-THE-DRAGON-LORD)
    (asserts! (> amount u0) ERR-INSUFFICIENT-TREASURE)
    
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (begin
        (var-set treasure-vault (+ (var-get treasure-vault) amount))
        (ok true)
      )
      error ERR-EMPTY-COFFERS
    )
  )
)

;; Seal/unseal the lair
(define-public (set-lair-sealed (sealed bool))
  (begin
    (asserts! (is-eq tx-sender DRAGON-LORD) ERR-NOT-THE-DRAGON-LORD)
    (var-set lair-sealed sealed)
    (ok true)
  )
)

;; Dragon lord treasure withdrawal
(define-public (dragon-lord-withdrawal (amount uint))
  (begin
    (asserts! (is-eq tx-sender DRAGON-LORD) ERR-NOT-THE-DRAGON-LORD)
    (asserts! (> amount u0) ERR-INSUFFICIENT-TREASURE)
    
    (match (as-contract (stx-transfer? amount tx-sender DRAGON-LORD))
      success (ok true)
      error ERR-EMPTY-COFFERS
    )
  )
)