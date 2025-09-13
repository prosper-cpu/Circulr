;; Circulr - Circular Economy Tracker
;; A smart contract for tracking product lifecycles and rewarding sustainable practices

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STAGE (err u102))
(define-constant ERR-ALREADY-REGISTERED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))

;; Token definition
(define-fungible-token circulr-token)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Product lifecycle stages
(define-constant STAGE-CREATED u1)
(define-constant STAGE-DISTRIBUTED u2)
(define-constant STAGE-SOLD u3)
(define-constant STAGE-USED u4)
(define-constant STAGE-RECYCLED u5)
(define-constant STAGE-DISPOSED u6)

;; Reward amounts for each sustainable action
(define-constant REWARD-CREATE u10)
(define-constant REWARD-RECYCLE u50)
(define-constant REWARD-PROPER-DISPOSAL u20)

;; Data structures
(define-map products
  { product-id: (string-ascii 64) }
  {
    manufacturer: principal,
    current-owner: principal,
    stage: uint,
    created-at: uint,
    recycled: bool,
    sustainability-score: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    products-created: uint,
    products-recycled: uint,
    total-rewards: uint,
    sustainability-rating: uint
  }
)

;; Product lifecycle events
(define-map lifecycle-events
  { product-id: (string-ascii 64), event-id: uint }
  {
    stage: uint,
    actor: principal,
    timestamp: uint,
    location: (optional (string-ascii 50)),
    notes: (optional (string-ascii 200))
  }
)

;; Event counter for each product
(define-map product-event-count
  { product-id: (string-ascii 64) }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-product (product-id (string-ascii 64)))
  (map-get? products { product-id: product-id })
)

(define-read-only (get-user-stats (user principal))
  (default-to 
    { products-created: u0, products-recycled: u0, total-rewards: u0, sustainability-rating: u0 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-token-balance (user principal))
  (ft-get-balance circulr-token user)
)

(define-read-only (get-lifecycle-event (product-id (string-ascii 64)) (event-id uint))
  (map-get? lifecycle-events { product-id: product-id, event-id: event-id })
)

(define-read-only (get-product-event-count (product-id (string-ascii 64)))
  (default-to { count: u0 } (map-get? product-event-count { product-id: product-id }))
)

;; Private functions

(define-private (update-user-stats (user principal) (products-created-delta uint) (products-recycled-delta uint) (rewards-delta uint))
  (let ((current-stats (get-user-stats user)))
    (map-set user-stats
      { user: user }
      {
        products-created: (+ (get products-created current-stats) products-created-delta),
        products-recycled: (+ (get products-recycled current-stats) products-recycled-delta),
        total-rewards: (+ (get total-rewards current-stats) rewards-delta),
        sustainability-rating: (calculate-sustainability-rating 
          (+ (get products-created current-stats) products-created-delta)
          (+ (get products-recycled current-stats) products-recycled-delta))
      }
    )
  )
)

(define-private (calculate-sustainability-rating (products-created uint) (products-recycled uint))
  (if (> products-created u0)
    (/ (* products-recycled u100) products-created)
    u0
  )
)

(define-private (add-lifecycle-event (product-id (string-ascii 64)) (stage uint) (location (optional (string-ascii 50))) (notes (optional (string-ascii 200))))
  (let ((event-count (get count (get-product-event-count product-id))))
    (begin
      (map-set lifecycle-events
        { product-id: product-id, event-id: (+ event-count u1) }
        {
          stage: stage,
          actor: tx-sender,
          timestamp: block-height,
          location: location,
          notes: notes
        }
      )
      (map-set product-event-count
        { product-id: product-id }
        { count: (+ event-count u1) }
      )
    )
  )
)

;; Public functions

(define-public (register-product (product-id (string-ascii 64)) (sustainability-score uint))
  (let ((existing-product (get-product product-id)))
    (if (is-some existing-product)
      ERR-ALREADY-REGISTERED
      (begin
        (map-set products
          { product-id: product-id }
          {
            manufacturer: tx-sender,
            current-owner: tx-sender,
            stage: STAGE-CREATED,
            created-at: block-height,
            recycled: false,
            sustainability-score: sustainability-score
          }
        )
        (add-lifecycle-event product-id STAGE-CREATED none (some "Product registered"))
        (try! (ft-mint? circulr-token REWARD-CREATE tx-sender))
        (update-user-stats tx-sender u1 u0 REWARD-CREATE)
        (ok product-id)
      )
    )
  )
)

(define-public (transfer-ownership (product-id (string-ascii 64)) (new-owner principal))
  (let ((product (unwrap! (get-product product-id) ERR-PRODUCT-NOT-FOUND)))
    (if (is-eq tx-sender (get current-owner product))
      (begin
        (map-set products
          { product-id: product-id }
          (merge product { current-owner: new-owner })
        )
        (add-lifecycle-event product-id (get stage product) none (some "Ownership transferred"))
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
  )
)

(define-public (update-stage (product-id (string-ascii 64)) (new-stage uint) (location (optional (string-ascii 50))) (notes (optional (string-ascii 200))))
  (let ((product (unwrap! (get-product product-id) ERR-PRODUCT-NOT-FOUND)))
    (if (or (is-eq tx-sender (get current-owner product)) (is-eq tx-sender (get manufacturer product)))
      (if (and (>= new-stage STAGE-CREATED) (<= new-stage STAGE-DISPOSED))
        (begin
          (map-set products
            { product-id: product-id }
            (merge product { stage: new-stage })
          )
          (add-lifecycle-event product-id new-stage location notes)
          (ok true)
        )
        ERR-INVALID-STAGE
      )
      ERR-UNAUTHORIZED
    )
  )
)

(define-public (recycle-product (product-id (string-ascii 64)) (location (optional (string-ascii 50))))
  (let ((product (unwrap! (get-product product-id) ERR-PRODUCT-NOT-FOUND)))
    (if (is-eq tx-sender (get current-owner product))
      (if (not (get recycled product))
        (begin
          (map-set products
            { product-id: product-id }
            (merge product { 
              stage: STAGE-RECYCLED,
              recycled: true 
            })
          )
          (add-lifecycle-event product-id STAGE-RECYCLED location (some "Product recycled"))
          (try! (ft-mint? circulr-token REWARD-RECYCLE tx-sender))
          (update-user-stats tx-sender u0 u1 REWARD-RECYCLE)
          (ok true)
        )
        (ok true) ;; Already recycled
      )
      ERR-UNAUTHORIZED
    )
  )
)

(define-public (dispose-product (product-id (string-ascii 64)) (location (optional (string-ascii 50))))
  (let ((product (unwrap! (get-product product-id) ERR-PRODUCT-NOT-FOUND)))
    (if (is-eq tx-sender (get current-owner product))
      (begin
        (map-set products
          { product-id: product-id }
          (merge product { stage: STAGE-DISPOSED })
        )
        (add-lifecycle-event product-id STAGE-DISPOSED location (some "Product properly disposed"))
        (try! (ft-mint? circulr-token REWARD-PROPER-DISPOSAL tx-sender))
        (update-user-stats tx-sender u0 u0 REWARD-PROPER-DISPOSAL)
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
  )
)

(define-public (transfer-tokens (recipient principal) (amount uint))
  (ft-transfer? circulr-token amount tx-sender recipient)
)

;; Admin functions (only contract owner)

(define-public (mint-tokens (recipient principal) (amount uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (ft-mint? circulr-token amount recipient)
    ERR-UNAUTHORIZED
  )
)

;; Initialize contract
(begin
  (try! (ft-mint? circulr-token u1000000 CONTRACT-OWNER))
  (print "Circulr contract initialized")
)