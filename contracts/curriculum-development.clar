;; title: curriculum-development
;; version: 1.0.0
;; summary: Develop peer-led curriculum and learning materials
;; description: Smart contract for collaborative curriculum creation and peer review

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u500))
(define-constant ERR_NOT_FOUND (err u501))
(define-constant ERR_INVALID_INPUT (err u502))
(define-constant ERR_ALREADY_EXISTS (err u503))
(define-constant ERR_INSUFFICIENT_REVIEWS (err u504))
(define-constant MIN_REVIEW_THRESHOLD u3)
(define-constant MAX_CURRICULUM_SIZE u10000) ;; max content length

;; data vars
(define-data-var next-curriculum-id uint u1)
(define-data-var next-module-id uint u1)
(define-data-var total-curriculums uint u0)
(define-data-var total-contributors uint u0)

;; data maps
;; Learning curriculum database
(define-map curriculums
    uint ;; curriculum-id
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        subject-area: (string-ascii 50),
        target-audience: (string-ascii 100),
        difficulty-level: uint, ;; 1-5 scale
        creator: principal,
        creation-date: uint,
        last-updated: uint,
        version: uint,
        status: (string-ascii 20), ;; "draft", "review", "approved", "deprecated"
        total-modules: uint,
        estimated-duration: uint, ;; in hours
        prerequisites: (list 5 uint) ;; prerequisite curriculum ids
    }
)

;; Learning modules within curriculums
(define-map curriculum-modules
    {curriculum-id: uint, module-id: uint}
    {
        title: (string-ascii 100),
        content: (string-ascii 2000),
        learning-objectives: (list 5 (string-ascii 100)),
        resources: (list 10 (string-ascii 200)),
        assessment-criteria: (string-ascii 500),
        module-order: uint,
        duration: uint, ;; in minutes
        module-type: (string-ascii 30), ;; "lecture", "practical", "assessment", "discussion"
        prerequisites: (list 3 uint)
    }
)

;; Peer review system
(define-map curriculum-reviews
    {curriculum-id: uint, reviewer: principal}
    {
        review-score: uint, ;; 1-5 stars
        review-comments: (string-ascii 500),
        review-date: uint,
        review-categories: (list 5 (string-ascii 50)), ;; "accuracy", "clarity", "completeness"
        category-scores: (list 5 uint),
        recommended-changes: (string-ascii 300),
        approved: bool
    }
)

;; Learning material repository
(define-map learning-resources
    uint ;; resource-id
    {
        title: (string-ascii 100),
        resource-type: (string-ascii 30), ;; "document", "video", "audio", "interactive"
        content-url: (string-ascii 200),
        description: (string-ascii 300),
        tags: (list 10 (string-ascii 30)),
        creator: principal,
        creation-date: uint,
        usage-count: uint,
        quality-rating: uint, ;; average rating
        associated-curriculums: (list 5 uint)
    }
)

;; Contributor profiles
(define-map contributors
    principal
    {
        display-name: (string-ascii 50),
        expertise-areas: (list 10 (string-ascii 50)),
        curriculums-created: uint,
        curriculums-reviewed: uint,
        resources-contributed: uint,
        reputation-score: uint, ;; 0-1000
        join-date: uint,
        last-activity: uint,
        verified-educator: bool
    }
)

;; Curriculum usage and feedback
(define-map curriculum-usage
    {curriculum-id: uint, learner: principal}
    {
        start-date: uint,
        completion-date: uint,
        progress-percentage: uint,
        modules-completed: uint,
        learner-rating: uint, ;; 1-5 stars
        learner-feedback: (string-ascii 300),
        difficulty-rating: uint, ;; 1-5 scale
        time-spent: uint ;; in minutes
    }
)

;; Learning path recommendations
(define-map learning-paths
    uint ;; path-id
    {
        path-name: (string-ascii 100),
        description: (string-ascii 400),
        curriculum-sequence: (list 10 uint),
        target-skill-level: uint, ;; 1-5 scale
        estimated-total-time: uint, ;; in hours
        creator: principal,
        popularity-score: uint,
        success-rate: uint ;; percentage of completers
    }
)

;; Content collaboration tracking
(define-map collaboration-sessions
    uint ;; session-id
    {
        curriculum-id: uint,
        participants: (list 10 principal),
        session-date: uint,
        changes-made: (string-ascii 500),
        consensus-reached: bool,
        next-steps: (string-ascii 300)
    }
)

;; Quality metrics
(define-map quality-metrics
    uint ;; curriculum-id
    {
        accuracy-score: uint, ;; 0-100
        clarity-score: uint, ;; 0-100
        completeness-score: uint, ;; 0-100
        engagement-score: uint, ;; 0-100
        total-reviews: uint,
        average-rating: uint,
        improvement-suggestions: uint
    }
)

;; private functions
(define-private (is-authorized-creator (curriculum-id uint) (user principal))
    (let (
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) false))
    )
    (or (is-eq user CONTRACT_OWNER)
        (is-eq user (get creator curriculum-data))))
)

(define-private (calculate-reputation-boost (action (string-ascii 20)))
    (if (is-eq action "create")
        u10
        (if (is-eq action "review")
            u5
            (if (is-eq action "contribute")
                u3
                u1))))

(define-private (update-contributor-reputation (contributor principal) (action (string-ascii 20)))
    (let (
        (current-data (default-to {display-name: "", expertise-areas: (list), curriculums-created: u0, curriculums-reviewed: u0, resources-contributed: u0, reputation-score: u0, join-date: u0, last-activity: u0, verified-educator: false}
                                 (map-get? contributors contributor)))
        (reputation-boost (calculate-reputation-boost action))
        (new-score (+ (get reputation-score current-data) reputation-boost))
    )
    (map-set contributors contributor 
            (merge current-data {reputation-score: new-score, last-activity: block-height}))
    )
)

(define-private (validate-curriculum-input (title (string-ascii 100)) (difficulty uint))
    (and (> (len title) u0)
         (and (>= difficulty u1) (<= difficulty u5)))
)

;; public functions

;; Create a new curriculum
(define-public (create-curriculum
    (title (string-ascii 100))
    (description (string-ascii 500))
    (subject-area (string-ascii 50))
    (target-audience (string-ascii 100))
    (difficulty-level uint)
    (estimated-duration uint)
    (prerequisites (list 5 uint))
)
    (let (
        (curriculum-id (var-get next-curriculum-id))
    )
        (asserts! (validate-curriculum-input title difficulty-level) ERR_INVALID_INPUT)
        (asserts! (> estimated-duration u0) ERR_INVALID_INPUT)
        
        ;; Create curriculum
        (map-set curriculums curriculum-id {
            title: title,
            description: description,
            subject-area: subject-area,
            target-audience: target-audience,
            difficulty-level: difficulty-level,
            creator: tx-sender,
            creation-date: block-height,
            last-updated: block-height,
            version: u1,
            status: "draft",
            total-modules: u0,
            estimated-duration: estimated-duration,
            prerequisites: prerequisites
        })
        
        ;; Initialize quality metrics
        (map-set quality-metrics curriculum-id {
            accuracy-score: u0,
            clarity-score: u0,
            completeness-score: u0,
            engagement-score: u0,
            total-reviews: u0,
            average-rating: u0,
            improvement-suggestions: u0
        })
        
        ;; Update contributor profile
        (let (
            (current-contributor (default-to {display-name: "", expertise-areas: (list), curriculums-created: u0, curriculums-reviewed: u0, resources-contributed: u0, reputation-score: u0, join-date: block-height, last-activity: u0, verified-educator: false}
                                           (map-get? contributors tx-sender)))
        )
        (map-set contributors tx-sender 
                (merge current-contributor {curriculums-created: (+ (get curriculums-created current-contributor) u1)}))
        )
        
        ;; Update reputation and counters
        (update-contributor-reputation tx-sender "create")
        (var-set next-curriculum-id (+ curriculum-id u1))
        (var-set total-curriculums (+ (var-get total-curriculums) u1))
        
        (ok curriculum-id)
    )
)

;; Add module to curriculum
(define-public (add-curriculum-module
    (curriculum-id uint)
    (title (string-ascii 100))
    (content (string-ascii 2000))
    (learning-objectives (list 5 (string-ascii 100)))
    (resources (list 10 (string-ascii 200)))
    (assessment-criteria (string-ascii 500))
    (duration uint)
    (module-type (string-ascii 30))
)
    (let (
        (module-id (var-get next-module-id))
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
        (module-key {curriculum-id: curriculum-id, module-id: module-id})
    )
        (asserts! (is-authorized-creator curriculum-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (asserts! (> duration u0) ERR_INVALID_INPUT)
        
        ;; Add module
        (map-set curriculum-modules module-key {
            title: title,
            content: content,
            learning-objectives: learning-objectives,
            resources: resources,
            assessment-criteria: assessment-criteria,
            module-order: (+ (get total-modules curriculum-data) u1),
            duration: duration,
            module-type: module-type,
            prerequisites: (list)
        })
        
        ;; Update curriculum module count
        (map-set curriculums curriculum-id 
                (merge curriculum-data {total-modules: (+ (get total-modules curriculum-data) u1),
                                       last-updated: block-height}))
        
        (var-set next-module-id (+ module-id u1))
        (ok module-id)
    )
)

;; Submit curriculum for peer review
(define-public (submit-for-review (curriculum-id uint))
    (let (
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
    )
        (asserts! (is-authorized-creator curriculum-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status curriculum-data) "draft") ERR_INVALID_INPUT)
        (asserts! (> (get total-modules curriculum-data) u0) ERR_INVALID_INPUT)
        
        (map-set curriculums curriculum-id (merge curriculum-data {status: "review"}))
        (ok true)
    )
)

;; Peer review curriculum
(define-public (review-curriculum
    (curriculum-id uint)
    (review-score uint)
    (review-comments (string-ascii 500))
    (category-scores (list 5 uint))
    (recommended-changes (string-ascii 300))
    (approved bool)
)
    (let (
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
        (review-key {curriculum-id: curriculum-id, reviewer: tx-sender})
    )
        (asserts! (not (is-eq tx-sender (get creator curriculum-data))) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status curriculum-data) "review") ERR_INVALID_INPUT)
        (asserts! (and (>= review-score u1) (<= review-score u5)) ERR_INVALID_INPUT)
        (asserts! (is-none (map-get? curriculum-reviews review-key)) ERR_ALREADY_EXISTS)
        
        ;; Submit review
        (map-set curriculum-reviews review-key {
            review-score: review-score,
            review-comments: review-comments,
            review-date: block-height,
            review-categories: (list "accuracy" "clarity" "completeness" "engagement" "relevance"),
            category-scores: category-scores,
            recommended-changes: recommended-changes,
            approved: approved
        })
        
        ;; Update quality metrics
        (let (
            (quality-data (default-to {accuracy-score: u0, clarity-score: u0, completeness-score: u0, engagement-score: u0, total-reviews: u0, average-rating: u0, improvement-suggestions: u0}
                                    (map-get? quality-metrics curriculum-id)))
            (new-total-reviews (+ (get total-reviews quality-data) u1))
        )
        (map-set quality-metrics curriculum-id 
                (merge quality-data {total-reviews: new-total-reviews,
                                    average-rating: (/ (+ (* (get average-rating quality-data) (get total-reviews quality-data)) review-score) new-total-reviews)})))
        
        ;; Update reviewer reputation
        (update-contributor-reputation tx-sender "review")
        
        (ok true)
    )
)

;; Approve curriculum after sufficient reviews
(define-public (approve-curriculum (curriculum-id uint))
    (let (
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
        (quality-data (unwrap! (map-get? quality-metrics curriculum-id) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status curriculum-data) "review") ERR_INVALID_INPUT)
        (asserts! (>= (get total-reviews quality-data) MIN_REVIEW_THRESHOLD) ERR_INSUFFICIENT_REVIEWS)
        (asserts! (>= (get average-rating quality-data) u3) ERR_INVALID_INPUT)
        
        (map-set curriculums curriculum-id (merge curriculum-data {status: "approved"}))
        (ok true)
    )
)

;; Record curriculum usage by learner
(define-public (start-curriculum
    (curriculum-id uint)
)
    (let (
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
        (usage-key {curriculum-id: curriculum-id, learner: tx-sender})
    )
        (asserts! (is-eq (get status curriculum-data) "approved") ERR_INVALID_INPUT)
        (asserts! (is-none (map-get? curriculum-usage usage-key)) ERR_ALREADY_EXISTS)
        
        (map-set curriculum-usage usage-key {
            start-date: block-height,
            completion-date: u0,
            progress-percentage: u0,
            modules-completed: u0,
            learner-rating: u0,
            learner-feedback: "",
            difficulty-rating: u0,
            time-spent: u0
        })
        
        (ok true)
    )
)

;; Update learning progress
(define-public (update-progress
    (curriculum-id uint)
    (modules-completed uint)
    (time-spent uint)
)
    (let (
        (usage-key {curriculum-id: curriculum-id, learner: tx-sender})
        (usage-data (unwrap! (map-get? curriculum-usage usage-key) ERR_NOT_FOUND))
        (curriculum-data (unwrap! (map-get? curriculums curriculum-id) ERR_NOT_FOUND))
        (progress-pct (if (> (get total-modules curriculum-data) u0)
                         (/ (* modules-completed u100) (get total-modules curriculum-data))
                         u0))
    )
        (asserts! (<= modules-completed (get total-modules curriculum-data)) ERR_INVALID_INPUT)
        
        (map-set curriculum-usage usage-key 
                (merge usage-data {
                    modules-completed: modules-completed,
                    progress-percentage: progress-pct,
                    time-spent: (+ (get time-spent usage-data) time-spent),
                    completion-date: (if (is-eq modules-completed (get total-modules curriculum-data)) block-height u0)
                }))
        
        (ok progress-pct)
    )
)

;; read only functions

(define-read-only (get-curriculum (curriculum-id uint))
    (map-get? curriculums curriculum-id)
)

(define-read-only (get-curriculum-module (curriculum-id uint) (module-id uint))
    (map-get? curriculum-modules {curriculum-id: curriculum-id, module-id: module-id})
)

(define-read-only (get-curriculum-review (curriculum-id uint) (reviewer principal))
    (map-get? curriculum-reviews {curriculum-id: curriculum-id, reviewer: reviewer})
)

(define-read-only (get-contributor (contributor principal))
    (map-get? contributors contributor)
)

(define-read-only (get-curriculum-usage (curriculum-id uint) (learner principal))
    (map-get? curriculum-usage {curriculum-id: curriculum-id, learner: learner})
)

(define-read-only (get-quality-metrics (curriculum-id uint))
    (map-get? quality-metrics curriculum-id)
)

(define-read-only (get-total-curriculums)
    (var-get total-curriculums)
)

(define-read-only (get-total-contributors)
    (var-get total-contributors)
)
