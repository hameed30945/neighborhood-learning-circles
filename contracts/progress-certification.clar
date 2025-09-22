;; title: progress-certification
;; version: 1.0.0
;; summary: Certify learning achievements and skill development
;; description: Smart contract for skill assessment, competency validation, and certification issuance

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u600))
(define-constant ERR_NOT_FOUND (err u601))
(define-constant ERR_INVALID_INPUT (err u602))
(define-constant ERR_ALREADY_EXISTS (err u603))
(define-constant ERR_INSUFFICIENT_SCORE (err u604))
(define-constant ERR_NOT_ELIGIBLE (err u605))
(define-constant MIN_PASSING_SCORE u70) ;; 70% minimum to pass
(define-constant MAX_ENDORSEMENTS u10) ;; maximum endorsements per skill

;; data vars
(define-data-var next-certification-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var total-certifications uint u0)
(define-data-var total-verified-skills uint u0)

;; data maps
;; Skill definitions and competency frameworks
(define-map skills
    uint ;; skill-id
    {
        skill-name: (string-ascii 100),
        category: (string-ascii 50), ;; "technical", "soft", "creative", "trade"
        description: (string-ascii 500),
        competency-levels: (list 5 (string-ascii 50)), ;; "beginner", "intermediate", "advanced", "expert", "master"
        assessment-criteria: (string-ascii 800),
        prerequisites: (list 3 uint),
        industry-relevance: uint, ;; 1-5 scale
        created-by: principal,
        verified: bool
    }
)

;; Individual learner profiles and skill tracking
(define-map learner-profiles
    principal
    {
        display-name: (string-ascii 50),
        learning-goals: (list 10 (string-ascii 100)),
        completed-assessments: uint,
        total-certifications: uint,
        skill-points: uint,
        reputation-score: uint, ;; 0-1000
        join-date: uint,
        last-activity: uint,
        verified-learner: bool
    }
)

;; Skill assessments and evaluations
(define-map assessments
    uint ;; assessment-id
    {
        skill-id: uint,
        assessor: principal,
        learner: principal,
        assessment-type: (string-ascii 30), ;; "practical", "theoretical", "portfolio", "peer-review"
        assessment-date: uint,
        score: uint, ;; 0-100
        competency-level: (string-ascii 20),
        feedback: (string-ascii 600),
        evidence-provided: (string-ascii 300),
        peer-validated: bool,
        verification-status: (string-ascii 20) ;; "pending", "verified", "rejected"
    }
)

;; Blockchain certificates
(define-map certifications
    uint ;; certification-id
    {
        learner: principal,
        skill-id: uint,
        competency-level: (string-ascii 20),
        assessment-scores: (list 5 uint),
        issue-date: uint,
        expiry-date: uint,
        issuing-authority: principal,
        certificate-hash: (string-ascii 64), ;; SHA256 hash for verification
        verification-url: (string-ascii 200),
        endorsements-count: uint,
        status: (string-ascii 20) ;; "active", "expired", "revoked"
    }
)

;; Peer endorsements and skill validation
(define-map skill-endorsements
    {skill-id: uint, learner: principal, endorser: principal}
    {
        endorsement-type: (string-ascii 30), ;; "skill-demonstration", "work-quality", "collaboration"
        endorsement-strength: uint, ;; 1-5 scale
        comments: (string-ascii 300),
        endorsement-date: uint,
        project-context: (string-ascii 200),
        verified: bool
    }
)

;; Learning milestones and achievements
(define-map learning-milestones
    {learner: principal, milestone-id: uint}
    {
        milestone-name: (string-ascii 100),
        description: (string-ascii 400),
        skills-involved: (list 5 uint),
        completion-date: uint,
        evidence-type: (string-ascii 50),
        evidence-url: (string-ascii 200),
        peer-witnesses: (list 3 principal),
        impact-score: uint, ;; 1-100
        verified: bool
    }
)

;; Competency portfolios
(define-map competency-portfolios
    principal
    {
        portfolio-title: (string-ascii 100),
        skill-showcase: (list 10 uint), ;; skill-ids
        project-examples: (list 5 (string-ascii 200)),
        testimonials: (list 5 (string-ascii 300)),
        portfolio-url: (string-ascii 200),
        last-updated: uint,
        view-count: uint,
        endorsement-score: uint
    }
)

;; Assessment rubrics and criteria
(define-map assessment-rubrics
    uint ;; skill-id
    {
        rubric-name: (string-ascii 100),
        evaluation-criteria: (list 10 (string-ascii 100)),
        scoring-guidelines: (string-ascii 1000),
        competency-indicators: (list 5 (string-ascii 200)),
        assessment-methods: (list 5 (string-ascii 100)),
        created-by: principal,
        peer-reviewed: bool
    }
)

;; Skill verification network
(define-map skill-verifiers
    principal
    {
        verifier-name: (string-ascii 100),
        expertise-areas: (list 10 uint), ;; skill-ids they can verify
        verification-count: uint,
        accuracy-rating: uint, ;; 0-100
        credentials: (string-ascii 300),
        active-status: bool,
        last-verification: uint
    }
)

;; Achievement badges and recognition
(define-map achievement-badges
    uint ;; badge-id
    {
        badge-name: (string-ascii 50),
        description: (string-ascii 200),
        criteria: (string-ascii 300),
        badge-image-url: (string-ascii 200),
        rarity: (string-ascii 20), ;; "common", "rare", "epic", "legendary"
        skills-required: (list 5 uint),
        minimum-competency: (string-ascii 20),
        total-awarded: uint
    }
)

;; private functions
(define-private (calculate-skill-points (assessment-score uint) (competency-level (string-ascii 20)))
    (let (
        (base-points (* assessment-score u10))
        (level-multiplier (if (is-eq competency-level "master")
                            u5
                            (if (is-eq competency-level "expert")
                                u4
                                (if (is-eq competency-level "advanced")
                                    u3
                                    (if (is-eq competency-level "intermediate")
                                        u2
                                        u1)))))
    )
    (/ (* base-points level-multiplier) u100))
)

(define-private (is-passing-score (score uint))
    (>= score MIN_PASSING_SCORE)
)

(define-private (determine-competency-level (score uint))
    (if (>= score u90)
        "master"
        (if (>= score u80)
            "expert"
            (if (>= score u70)
                "advanced"
                (if (>= score u60)
                    "intermediate"
                    "beginner"))))
)

(define-private (is-authorized-assessor (skill-id uint) (assessor principal))
    (or (is-eq assessor CONTRACT_OWNER)
        (is-some (map-get? skill-verifiers assessor)))
)

(define-private (update-learner-reputation (learner principal) (points uint))
    (let (
        (current-profile (default-to {display-name: "", learning-goals: (list), completed-assessments: u0, total-certifications: u0, skill-points: u0, reputation-score: u0, join-date: u0, last-activity: u0, verified-learner: false}
                                    (map-get? learner-profiles learner)))
        (new-reputation (+ (get reputation-score current-profile) points))
    )
    (map-set learner-profiles learner 
            (merge current-profile {reputation-score: new-reputation, last-activity: block-height}))
    )
)

;; public functions

;; Define a new skill for assessment
(define-public (define-skill
    (skill-name (string-ascii 100))
    (category (string-ascii 50))
    (description (string-ascii 500))
    (competency-levels (list 5 (string-ascii 50)))
    (assessment-criteria (string-ascii 800))
    (prerequisites (list 3 uint))
    (industry-relevance uint)
)
    (let (
        (skill-id (var-get next-assessment-id))
    )
        (asserts! (> (len skill-name) u0) ERR_INVALID_INPUT)
        (asserts! (and (>= industry-relevance u1) (<= industry-relevance u5)) ERR_INVALID_INPUT)
        
        (map-set skills skill-id {
            skill-name: skill-name,
            category: category,
            description: description,
            competency-levels: competency-levels,
            assessment-criteria: assessment-criteria,
            prerequisites: prerequisites,
            industry-relevance: industry-relevance,
            created-by: tx-sender,
            verified: false
        })
        
        (var-set next-assessment-id (+ skill-id u1))
        (ok skill-id)
    )
)

;; Conduct skill assessment
(define-public (conduct-assessment
    (skill-id uint)
    (learner principal)
    (assessment-type (string-ascii 30))
    (score uint)
    (feedback (string-ascii 600))
    (evidence-provided (string-ascii 300))
)
    (let (
        (assessment-id (var-get next-assessment-id))
        (competency-level (determine-competency-level score))
        (skill-points (calculate-skill-points score competency-level))
    )
        (asserts! (is-authorized-assessor skill-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (and (>= score u0) (<= score u100)) ERR_INVALID_INPUT)
        (asserts! (is-some (map-get? skills skill-id)) ERR_NOT_FOUND)
        
        ;; Record assessment
        (map-set assessments assessment-id {
            skill-id: skill-id,
            assessor: tx-sender,
            learner: learner,
            assessment-type: assessment-type,
            assessment-date: block-height,
            score: score,
            competency-level: competency-level,
            feedback: feedback,
            evidence-provided: evidence-provided,
            peer-validated: false,
            verification-status: "pending"
        })
        
        ;; Update learner profile
        (let (
            (current-profile (default-to {display-name: "", learning-goals: (list), completed-assessments: u0, total-certifications: u0, skill-points: u0, reputation-score: u0, join-date: block-height, last-activity: u0, verified-learner: false}
                                        (map-get? learner-profiles learner)))
        )
        (map-set learner-profiles learner 
                (merge current-profile {
                    completed-assessments: (+ (get completed-assessments current-profile) u1),
                    skill-points: (+ (get skill-points current-profile) skill-points),
                    last-activity: block-height
                }))
        )
        
        ;; Update reputation if passing score
        (if (is-passing-score score)
            (update-learner-reputation learner u20)
            (update-learner-reputation learner u5))
        
        (var-set next-assessment-id (+ assessment-id u1))
        (ok assessment-id)
    )
)

;; Issue certification for verified competency
(define-public (issue-certification
    (learner principal)
    (skill-id uint)
    (assessment-scores (list 5 uint))
    (expiry-months uint)
    (certificate-hash (string-ascii 64))
    (verification-url (string-ascii 200))
)
    (let (
        (certification-id (var-get next-certification-id))
        (skill-data (unwrap! (map-get? skills skill-id) ERR_NOT_FOUND))
        (average-score (/ (fold + assessment-scores u0) (len assessment-scores)))
        (competency-level (determine-competency-level average-score))
    )
        (asserts! (is-authorized-assessor skill-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-passing-score average-score) ERR_INSUFFICIENT_SCORE)
        (asserts! (> expiry-months u0) ERR_INVALID_INPUT)
        
        ;; Issue certification
        (map-set certifications certification-id {
            learner: learner,
            skill-id: skill-id,
            competency-level: competency-level,
            assessment-scores: assessment-scores,
            issue-date: block-height,
            expiry-date: (+ block-height (* expiry-months u4320)), ;; Approximate blocks per month
            issuing-authority: tx-sender,
            certificate-hash: certificate-hash,
            verification-url: verification-url,
            endorsements-count: u0,
            status: "active"
        })
        
        ;; Update learner certification count
        (let (
            (current-profile (default-to {display-name: "", learning-goals: (list), completed-assessments: u0, total-certifications: u0, skill-points: u0, reputation-score: u0, join-date: block-height, last-activity: u0, verified-learner: false}
                                        (map-get? learner-profiles learner)))
        )
        (map-set learner-profiles learner 
                (merge current-profile {total-certifications: (+ (get total-certifications current-profile) u1)}))
        )
        
        ;; Update global counters and reputation
        (var-set next-certification-id (+ certification-id u1))
        (var-set total-certifications (+ (var-get total-certifications) u1))
        (update-learner-reputation learner u50)
        
        (ok certification-id)
    )
)

;; Provide peer endorsement for skill demonstration
(define-public (endorse-skill
    (skill-id uint)
    (learner principal)
    (endorsement-type (string-ascii 30))
    (endorsement-strength uint)
    (comments (string-ascii 300))
    (project-context (string-ascii 200))
)
    (let (
        (endorsement-key {skill-id: skill-id, learner: learner, endorser: tx-sender})
    )
        (asserts! (not (is-eq tx-sender learner)) ERR_UNAUTHORIZED)
        (asserts! (and (>= endorsement-strength u1) (<= endorsement-strength u5)) ERR_INVALID_INPUT)
        (asserts! (is-some (map-get? skills skill-id)) ERR_NOT_FOUND)
        (asserts! (is-none (map-get? skill-endorsements endorsement-key)) ERR_ALREADY_EXISTS)
        
        ;; Record endorsement
        (map-set skill-endorsements endorsement-key {
            endorsement-type: endorsement-type,
            endorsement-strength: endorsement-strength,
            comments: comments,
            endorsement-date: block-height,
            project-context: project-context,
            verified: false
        })
        
        ;; Update learner reputation based on endorsement strength
        (update-learner-reputation learner (* endorsement-strength u5))
        
        (ok true)
    )
)

;; Record learning milestone
(define-public (record-milestone
    (milestone-name (string-ascii 100))
    (description (string-ascii 400))
    (skills-involved (list 5 uint))
    (evidence-type (string-ascii 50))
    (evidence-url (string-ascii 200))
    (impact-score uint)
)
    (let (
        (milestone-id (var-get next-assessment-id))
        (milestone-key {learner: tx-sender, milestone-id: milestone-id})
    )
        (asserts! (> (len milestone-name) u0) ERR_INVALID_INPUT)
        (asserts! (and (>= impact-score u1) (<= impact-score u100)) ERR_INVALID_INPUT)
        
        (map-set learning-milestones milestone-key {
            milestone-name: milestone-name,
            description: description,
            skills-involved: skills-involved,
            completion-date: block-height,
            evidence-type: evidence-type,
            evidence-url: evidence-url,
            peer-witnesses: (list),
            impact-score: impact-score,
            verified: false
        })
        
        ;; Update reputation based on impact
        (update-learner-reputation tx-sender impact-score)
        
        (var-set next-assessment-id (+ milestone-id u1))
        (ok milestone-id)
    )
)

;; Verify assessment or milestone
(define-public (verify-achievement
    (achievement-type (string-ascii 20)) ;; "assessment" or "milestone"
    (achievement-id uint)
)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        (if (is-eq achievement-type "assessment")
            (let (
                (assessment-data (unwrap! (map-get? assessments achievement-id) ERR_NOT_FOUND))
            )
            (map-set assessments achievement-id (merge assessment-data {verification-status: "verified"}))
            (var-set total-verified-skills (+ (var-get total-verified-skills) u1))
            )
            ;; Handle milestone verification logic here if needed
            true
        )
        
        (ok true)
    )
)

;; Update competency portfolio
(define-public (update-portfolio
    (portfolio-title (string-ascii 100))
    (skill-showcase (list 10 uint))
    (project-examples (list 5 (string-ascii 200)))
    (testimonials (list 5 (string-ascii 300)))
    (portfolio-url (string-ascii 200))
)
    (begin
        (asserts! (> (len portfolio-title) u0) ERR_INVALID_INPUT)
        
        (map-set competency-portfolios tx-sender {
            portfolio-title: portfolio-title,
            skill-showcase: skill-showcase,
            project-examples: project-examples,
            testimonials: testimonials,
            portfolio-url: portfolio-url,
            last-updated: block-height,
            view-count: u0,
            endorsement-score: u0
        })
        
        (ok true)
    )
)

;; read only functions

(define-read-only (get-skill (skill-id uint))
    (map-get? skills skill-id)
)

(define-read-only (get-learner-profile (learner principal))
    (map-get? learner-profiles learner)
)

(define-read-only (get-assessment (assessment-id uint))
    (map-get? assessments assessment-id)
)

(define-read-only (get-certification (certification-id uint))
    (map-get? certifications certification-id)
)

(define-read-only (get-skill-endorsement (skill-id uint) (learner principal) (endorser principal))
    (map-get? skill-endorsements {skill-id: skill-id, learner: learner, endorser: endorser})
)

(define-read-only (get-learning-milestone (learner principal) (milestone-id uint))
    (map-get? learning-milestones {learner: learner, milestone-id: milestone-id})
)

(define-read-only (get-competency-portfolio (learner principal))
    (map-get? competency-portfolios learner)
)

(define-read-only (get-total-certifications)
    (var-get total-certifications)
)

(define-read-only (get-total-verified-skills)
    (var-get total-verified-skills)
)

(define-read-only (calculate-competency-level (score uint))
    (determine-competency-level score)
)
