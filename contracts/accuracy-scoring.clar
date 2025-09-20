;; Accuracy Scoring Smart Contract
;; Track accuracy scores for news outlets and individual reporters

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1200))
(define-constant ERR-INVALID-DATA (err u1201))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var score-record-id-counter uint u0)

;; Data maps for accuracy tracking
(define-map accuracy-scores
  { source-type: (string-ascii 20), source-id: uint }
  {
    total-stories: uint,
    accurate-stories: uint,
    accuracy-percentage: uint,
    trust-score: uint,
    last-updated: uint
  }
)

(define-map score-history
  { record-id: uint }
  {
    source-type: (string-ascii 20),
    source-id: uint,
    story-id: uint,
    accuracy-score: uint,
    impact-weight: uint,
    recorded-at: uint
  }
)

;; Public functions
(define-public (record-accuracy-score
    (source-type (string-ascii 20))
    (source-id uint)
    (story-id uint)
    (accuracy-score uint)
    (impact-weight uint)
  )
  (let (
    (new-record-id (+ (var-get score-record-id-counter) u1))
  )
    (asserts! (<= accuracy-score u100) ERR-INVALID-DATA)
    (asserts! (<= impact-weight u100) ERR-INVALID-DATA)
    
    (map-set score-history
      { record-id: new-record-id }
      {
        source-type: source-type,
        source-id: source-id,
        story-id: story-id,
        accuracy-score: accuracy-score,
        impact-weight: impact-weight,
        recorded-at: burn-block-height
      }
    )
    
    ;; Update aggregate scores
    (match (map-get? accuracy-scores { source-type: source-type, source-id: source-id })
      current-score
      (let (
        (new-total (+ (get total-stories current-score) u1))
        (new-accurate (if (>= accuracy-score u70) (+ (get accurate-stories current-score) u1) (get accurate-stories current-score)))
        (new-percentage (if (> new-total u0) (/ (* new-accurate u100) new-total) u0))
      )
        (map-set accuracy-scores
          { source-type: source-type, source-id: source-id }
          {
            total-stories: new-total,
            accurate-stories: new-accurate,
            accuracy-percentage: new-percentage,
            trust-score: new-percentage,
            last-updated: burn-block-height
          }
        )
      )
      (map-set accuracy-scores
        { source-type: source-type, source-id: source-id }
        {
          total-stories: u1,
          accurate-stories: (if (>= accuracy-score u70) u1 u0),
          accuracy-percentage: accuracy-score,
          trust-score: accuracy-score,
          last-updated: burn-block-height
        }
      )
    )
    
    (var-set score-record-id-counter new-record-id)
    (ok new-record-id)
  )
)

;; Read-only functions
(define-read-only (get-accuracy-score (source-type (string-ascii 20)) (source-id uint))
  (map-get? accuracy-scores { source-type: source-type, source-id: source-id })
)

(define-read-only (get-score-record (record-id uint))
  (map-get? score-history { record-id: record-id })
)

(define-read-only (get-trust-score (source-type (string-ascii 20)) (source-id uint))
  (match (map-get? accuracy-scores { source-type: source-type, source-id: source-id })
    score (get trust-score score)
    u0
  )
)

(define-read-only (get-counter)
  (var-get score-record-id-counter)
)
