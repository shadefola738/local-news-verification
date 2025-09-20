;; Fact-Checking Smart Contract
;; Community-based fact-checking process for local news stories

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1100))
(define-constant ERR-STORY-NOT-FOUND (err u1101))
(define-constant ERR-INVALID-DATA (err u1102))
(define-constant ERR-ALREADY-CHECKED (err u1103))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var story-id-counter uint u0)
(define-data-var fact-check-id-counter uint u0)

;; Data maps for fact-checking stories
(define-map news-stories
  { story-id: uint }
  {
    title: (string-ascii 200),
    content-hash: (string-ascii 64),
    source-id: uint,
    source-type: (string-ascii 20),
    submitted-at: uint,
    fact-checked: bool,
    accuracy-score: uint
  }
)

(define-map fact-checks
  { fact-check-id: uint }
  {
    story-id: uint,
    checker: principal,
    accuracy-rating: uint,
    evidence: (string-ascii 500),
    methodology: (string-ascii 300),
    checked-at: uint
  }
)

;; Public functions
(define-public (submit-story
    (title (string-ascii 200))
    (content-hash (string-ascii 64))
    (source-id uint)
    (source-type (string-ascii 20))
  )
  (let (
    (new-story-id (+ (var-get story-id-counter) u1))
  )
    (map-set news-stories
      { story-id: new-story-id }
      {
        title: title,
        content-hash: content-hash,
        source-id: source-id,
        source-type: source-type,
        submitted-at: burn-block-height,
        fact-checked: false,
        accuracy-score: u0
      }
    )
    (var-set story-id-counter new-story-id)
    (ok new-story-id)
  )
)

(define-public (submit-fact-check
    (story-id uint)
    (accuracy-rating uint)
    (evidence (string-ascii 500))
    (methodology (string-ascii 300))
  )
  (let (
    (new-fact-check-id (+ (var-get fact-check-id-counter) u1))
  )
    (asserts! (<= accuracy-rating u100) ERR-INVALID-DATA)
    
    (map-set fact-checks
      { fact-check-id: new-fact-check-id }
      {
        story-id: story-id,
        checker: tx-sender,
        accuracy-rating: accuracy-rating,
        evidence: evidence,
        methodology: methodology,
        checked-at: burn-block-height
      }
    )
    
    (var-set fact-check-id-counter new-fact-check-id)
    (ok new-fact-check-id)
  )
)

;; Read-only functions
(define-read-only (get-story (story-id uint))
  (map-get? news-stories { story-id: story-id })
)

(define-read-only (get-fact-check (fact-check-id uint))
  (map-get? fact-checks { fact-check-id: fact-check-id })
)

(define-read-only (get-counters)
  {
    stories: (var-get story-id-counter),
    fact-checks: (var-get fact-check-id-counter)
  }
)
