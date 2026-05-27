import collections
import collections.abc
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_SHAPE

def create_presentation():
    prs = Presentation()
    
    # Set slide dimensions to widescreen (16:9)
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    
    # Colors
    FOREST_GREEN = RGBColor(30, 58, 47)      # #1E3A2F
    DARK_GREEN = RGBColor(26, 60, 52)        # #1A3C34
    MINT_GREEN = RGBColor(125, 211, 161)     # #7DD3A1
    SLATE_GREY = RGBColor(51, 65, 85)        # #334155
    WARM_CREAM = RGBColor(244, 243, 237)     # #F4F3ED
    WHITE = RGBColor(255, 255, 255)
    LIGHT_GREEN_BG = RGBColor(232, 240, 238) # #E8F0EE
    
    # Helper to set solid background color
    def set_slide_bg(slide, color):
        background = slide.background
        fill = background.fill
        fill.solid()
        fill.fore_color.rgb = color

    # Helper to add section headers to slides
    def add_slide_header(slide, title_text):
        # Clean background
        set_slide_bg(slide, WARM_CREAM)
        
        # Vertical accent bar
        accent = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0.8), Inches(0.6), Inches(0.08), Inches(0.6))
        accent.fill.solid()
        accent.fill.fore_color.rgb = MINT_GREEN
        accent.line.fill.background()
        
        # Title text
        txBox = slide.shapes.add_textbox(Inches(1.0), Inches(0.5), Inches(11.5), Inches(0.8))
        tf = txBox.text_frame
        tf.word_wrap = True
        tf.margin_top = Inches(0.05)
        tf.margin_left = Inches(0.05)
        
        p = tf.paragraphs[0]
        p.text = title_text
        p.font.name = 'Helvetica'
        p.font.size = Pt(28)
        p.font.bold = True
        p.font.color.rgb = FOREST_GREEN

    # Helper to create a card shape
    def add_card(slide, left, top, width, height, bg_color=WHITE, border_color=None):
        card = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, left, top, width, height)
        card.fill.solid()
        card.fill.fore_color.rgb = bg_color
        if border_color:
            card.line.color.rgb = border_color
            card.line.width = Pt(1.5)
        else:
            card.line.fill.background()
        return card

    # Use blank layout for custom slides
    blank_slide_layout = prs.slide_layouts[6]
    
    # ----------------------------------------------------
    # SLIDE 1: Title Slide (Dark Theme)
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    set_slide_bg(slide, FOREST_GREEN)
    
    # Large Decorative Card/Accents
    decor = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0), Inches(7.2), Inches(13.333), Inches(0.3))
    decor.fill.solid()
    decor.fill.fore_color.rgb = MINT_GREEN
    decor.line.fill.background()
    
    # Main Title Box
    title_box = slide.shapes.add_textbox(Inches(1.0), Inches(2.2), Inches(11.333), Inches(3.5))
    tf = title_box.text_frame
    tf.word_wrap = True
    
    # Subtitle
    p_sub = tf.paragraphs[0]
    p_sub.text = "INTELLIGENT AGRICULTURAL QUALITY CONTROL & MANAGEMENT"
    p_sub.font.name = 'Helvetica'
    p_sub.font.size = Pt(13)
    p_sub.font.bold = True
    p_sub.font.color.rgb = MINT_GREEN
    p_sub.space_after = Pt(14)
    
    # Main Title
    p_title = tf.add_paragraph()
    p_title.text = "AgroGrade"
    p_title.font.name = 'Helvetica'
    p_title.font.size = Pt(64)
    p_title.font.bold = True
    p_title.font.color.rgb = WHITE
    p_title.space_after = Pt(10)
    
    # Description
    p_desc = tf.add_paragraph()
    p_desc.text = "An AI vision platform enabling real-time fruit grading for inspectors and comprehensive database metrics for administrators."
    p_desc.font.name = 'Helvetica'
    p_desc.font.size = Pt(18)
    p_desc.font.color.rgb = WARM_CREAM
    p_desc.space_after = Pt(30)

    # Version Footer
    p_ver = tf.add_paragraph()
    p_ver.text = "Project Overview & Specifications  |  v1.1.7"
    p_ver.font.name = 'Helvetica'
    p_ver.font.size = Pt(12)
    p_ver.font.color.rgb = MINT_GREEN

    # ----------------------------------------------------
    # SLIDE 2: Project Overview & Core Vision
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Project Overview & Vision")
    
    # Left Column: Detailed Paragraph
    left_box = slide.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(5.5), Inches(4.8))
    tf_left = left_box.text_frame
    tf_left.word_wrap = True
    
    p = tf_left.paragraphs[0]
    p.text = "What is AgroGrade?"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(14)
    
    p2 = tf_left.add_paragraph()
    p2.text = "AgroGrade is an intelligent, cross-platform agricultural quality control and management application built with Flutter. It streamlines the fruit grading and inspection workflow using AI vision, providing real-time quality classification for field inspectors and a comprehensive management panel for administrators."
    p2.font.name = 'Helvetica'
    p2.font.size = Pt(16)
    p2.font.color.rgb = SLATE_GREY
    p2.line_spacing = 1.3
    p2.space_after = Pt(20)

    p3 = tf_left.add_paragraph()
    p3.text = "By replacing manual inspection with mobile-first AI classification, AgroGrade reduces grading overhead, increases standardization, and connects the field directly to the supply chain ledger."
    p3.font.name = 'Helvetica'
    p3.font.size = Pt(16)
    p3.font.color.rgb = SLATE_GREY
    p3.line_spacing = 1.3

    # Right Column: Core Value Pillars (Cards)
    pillars = [
        ("AI-Vision Integration", "Automated computer vision pipelines replace human subjectivity with repeatable, high-confidence results."),
        ("Cross-Platform Delivery", "A single codebase targets Web/PWA, iOS, and Android, guaranteeing field inspector access on any hardware."),
        ("Real-time Supply Chain Ledger", "Field scan telemetry immediately updates centralized inventories, tracking supplier quality scores in real-time.")
    ]
    
    for i, (title, desc) in enumerate(pillars):
        top_pos = Inches(1.8 + i * 1.6)
        # Background card
        add_card(slide, Inches(6.8), top_pos, Inches(5.7), Inches(1.4), bg_color=WHITE)
        
        # Card header accent
        accent = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(6.8), top_pos, Inches(0.06), Inches(1.4))
        accent.fill.solid()
        accent.fill.fore_color.rgb = FOREST_GREEN
        accent.line.fill.background()
        
        # Text inside card
        tx = slide.shapes.add_textbox(Inches(7.0), top_pos + Inches(0.15), Inches(5.3), Inches(1.1))
        tf_tx = tx.text_frame
        tf_tx.word_wrap = True
        tf_tx.margin_top = tf_tx.margin_left = tf_tx.margin_bottom = tf_tx.margin_right = 0
        
        p = tf_tx.paragraphs[0]
        p.text = title
        p.font.name = 'Helvetica'
        p.font.size = Pt(16)
        p.font.bold = True
        p.font.color.rgb = FOREST_GREEN
        p.space_after = Pt(4)
        
        p2 = tf_tx.add_paragraph()
        p2.text = desc
        p2.font.name = 'Helvetica'
        p2.font.size = Pt(13)
        p2.font.color.rgb = SLATE_GREY

    # ----------------------------------------------------
    # SLIDE 3: Key Features — Inspector (Staff) App
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Inspector (Staff) Application")
    
    # 4 Columns for features
    card_width = Inches(2.7)
    card_gap = Inches(0.3)
    start_left = Inches(0.8)
    
    features = [
        ("AI Vision Viewfinder", "Custom mobile camera interface built for field deployment.", [
            "Prioritizes rear lenses",
            "Real-time digital zoom",
            "1x, 2x, 4x quick presets",
            "Smooth slider control"
        ]),
        ("Targeted Digital Crop", "Programmatic cropping module optimizing AI pipeline input.", [
            "Ensures centered focus",
            "Auto-scaling of frames",
            "Pre-classification crop",
            "Improves prediction accuracy"
        ]),
        ("AI Classification Engine", "On-device classification & intuitive user feedback.", [
            "Identifies fruit species",
            "Quality grade mapping",
            "Returns confidence score",
            "Premium slide-up result sheet"
        ]),
        ("Inspection History", "Offline-safe historical log of completed inspections.", [
            "Chronological log list",
            "Swipe-to-refresh sync",
            "Visual status badges",
            "Pinch-to-zoom image viewer"
        ])
    ]
    
    for i, (title, desc, points) in enumerate(features):
        left_pos = start_left + i * (card_width + card_gap)
        
        # Card Background
        add_card(slide, left_pos, Inches(1.8), card_width, Inches(4.8), bg_color=WHITE)
        
        # Accent top bar for card
        top_bar = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, left_pos, Inches(1.8), card_width, Inches(0.1))
        top_bar.fill.solid()
        top_bar.fill.fore_color.rgb = MINT_GREEN
        top_bar.line.fill.background()
        
        # Text box
        tx = slide.shapes.add_textbox(left_pos + Inches(0.15), Inches(2.0), card_width - Inches(0.3), Inches(4.4))
        tf_tx = tx.text_frame
        tf_tx.word_wrap = True
        tf_tx.margin_top = tf_tx.margin_left = tf_tx.margin_bottom = tf_tx.margin_right = 0
        
        p = tf_tx.paragraphs[0]
        p.text = title
        p.font.name = 'Helvetica'
        p.font.size = Pt(17)
        p.font.bold = True
        p.font.color.rgb = FOREST_GREEN
        p.space_after = Pt(10)
        
        p2 = tf_tx.add_paragraph()
        p2.text = desc
        p2.font.name = 'Helvetica'
        p2.font.size = Pt(12)
        p2.font.color.rgb = SLATE_GREY
        p2.space_after = Pt(14)
        
        for pt in points:
            p_pt = tf_tx.add_paragraph()
            p_pt.text = f"• {pt}"
            p_pt.font.name = 'Helvetica'
            p_pt.font.size = Pt(12)
            p_pt.font.color.rgb = SLATE_GREY
            p_pt.space_after = Pt(4)

    # ----------------------------------------------------
    # SLIDE 4: Key Features — Admin Dashboard Suite
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Admin Dashboard Suite")
    
    # 3x2 Grid layout for the admin modules
    admin_cards = [
        ("Executive Overview", "High-level operations command center.", [
            "Core KPI metrics (Inspections, Pass %)",
            "Real-time defect category trends",
            "Scan volume & distribution charts"
        ]),
        ("Supplier Management", "Consolidated farm & supplier directory.", [
            "Individual quality score calculation",
            "Supplier active/inactive status toggle",
            "New supplier generation dashboard"
        ]),
        ("Inventory Matrix", "Live warehouse stock and storage tracker.", [
            "Stock levels across multiple facilities",
            "Full CRUD management capabilities",
            "Dynamic supplier association tags"
        ]),
        ("User Permissions", "Role-based authorization control panel.", [
            "Admin vs. Staff authorization tiers",
            "User activation/deactivation toggles",
            "Firebase Auth user limit protections"
        ]),
        ("System Settings", "Core application operational thresholds.", [
            "Minimum AI confidence requirements",
            "Target machine learning model versions",
            "Maintenance mode & fruit registry controls"
        ]),
        ("Diagnostics Console", "Developer & operator connection diagnostics.", [
            "Live Firebase & Firestore ping tests",
            "Button-press & event debug logging",
            "Real-time asynchronous trace view"
        ])
    ]
    
    card_w = Inches(3.6)
    card_h = Inches(2.1)
    gap_x = Inches(0.4)
    gap_y = Inches(0.4)
    start_x = Inches(0.8)
    start_y = Inches(1.8)
    
    for idx, (title, desc, points) in enumerate(admin_cards):
        col = idx % 3
        row = idx // 3
        
        x = start_x + col * (card_w + gap_x)
        y = start_y + row * (card_h + gap_y)
        
        # Background card
        add_card(slide, x, y, card_w, card_h, bg_color=WHITE)
        
        # Text box
        tx = slide.shapes.add_textbox(x + Inches(0.2), y + Inches(0.15), card_w - Inches(0.4), card_h - Inches(0.3))
        tf_tx = tx.text_frame
        tf_tx.word_wrap = True
        tf_tx.margin_top = tf_tx.margin_left = tf_tx.margin_bottom = tf_tx.margin_right = 0
        
        p = tf_tx.paragraphs[0]
        p.text = title
        p.font.name = 'Helvetica'
        p.font.size = Pt(16)
        p.font.bold = True
        p.font.color.rgb = FOREST_GREEN
        p.space_after = Pt(4)
        
        p2 = tf_tx.add_paragraph()
        p2.text = desc
        p2.font.name = 'Helvetica'
        p2.font.size = Pt(12)
        p2.font.italic = True
        p2.font.color.rgb = SLATE_GREY
        p2.space_after = Pt(8)
        
        for pt in points:
            p_pt = tf_tx.add_paragraph()
            p_pt.text = f"• {pt}"
            p_pt.font.name = 'Helvetica'
            p_pt.font.size = Pt(11)
            p_pt.font.color.rgb = SLATE_GREY
            p_pt.space_after = Pt(2)

    # ----------------------------------------------------
    # SLIDE 5: Reporting & Export Module
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Reporting & Export Module")
    
    # 3 Columns representing export formats
    col_w = Inches(3.6)
    col_gap = Inches(0.4)
    col_start = Inches(0.8)
    
    formats = [
        ("CSV Export", "Raw Data Integrity", [
            "Downloads RFC 4180-compliant comma-separated spreadsheet formats.",
            "Optimized for quick scripting, raw database migrations, and pipeline integrations.",
            "Includes full timestamp, raw confidence values, and UUID references."
        ], MINT_GREEN),
        ("XLSX Export", "Business Intelligence", [
            "Outputs fully formatted spreadsheets with custom layout parameters.",
            "Features auto-fitted column widths, styled header blocks, and color-coded grade bands.",
            "Ready for direct ingestion by corporate management and finance teams."
        ], FOREST_GREEN),
        ("PDF Export", "Print & Audit Ready", [
            "Generates layout-locked, print-ready documents directly from browser/app context.",
            "Features official AgroGrade branding headers, summary metrics, and inspection details.",
            "Includes clean, page-bounded database status summaries."
        ], SLATE_GREY)
    ]
    
    for i, (title, subtitle, bullets, color) in enumerate(formats):
        x = col_start + i * (col_w + col_gap)
        
        # Add Card
        add_card(slide, x, Inches(1.8), col_w, Inches(4.8), bg_color=WHITE)
        
        # Colored Title Header on the Card
        hdr_shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, x, Inches(1.8), col_w, Inches(1.0))
        hdr_shape.fill.solid()
        hdr_shape.fill.fore_color.rgb = color
        hdr_shape.line.fill.background()
        
        # Header text
        tx_hdr = slide.shapes.add_textbox(x, Inches(1.9), col_w, Inches(0.8))
        tf_hdr = tx_hdr.text_frame
        tf_hdr.word_wrap = True
        
        p = tf_hdr.paragraphs[0]
        p.alignment = PP_ALIGN.CENTER
        p.text = title
        p.font.name = 'Helvetica'
        p.font.size = Pt(20)
        p.font.bold = True
        p.font.color.rgb = WHITE
        
        p_sub = tf_hdr.add_paragraph()
        p_sub.alignment = PP_ALIGN.CENTER
        p_sub.text = subtitle
        p_sub.font.name = 'Helvetica'
        p_sub.font.size = Pt(11)
        p_sub.font.italic = True
        p_sub.font.color.rgb = LIGHT_GREEN_BG if color != MINT_GREEN else FOREST_GREEN
        
        # Card Body text
        tx_body = slide.shapes.add_textbox(x + Inches(0.2), Inches(3.0), col_w - Inches(0.4), Inches(3.4))
        tf_body = tx_body.text_frame
        tf_body.word_wrap = True
        tf_body.margin_left = tf_body.margin_right = 0
        
        for bullet in bullets:
            p_b = tf_body.add_paragraph()
            p_b.text = bullet
            p_b.font.name = 'Helvetica'
            p_b.font.size = Pt(13)
            p_b.font.color.rgb = SLATE_GREY
            p_b.space_after = Pt(12)

    # ----------------------------------------------------
    # SLIDE 6: Technology Stack & Architecture
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Technology Stack & Core Libraries")
    
    # Left Box: Core Tech Stack
    add_card(slide, Inches(0.8), Inches(1.8), Inches(5.6), Inches(4.8), bg_color=WHITE)
    tx_left = slide.shapes.add_textbox(Inches(1.0), Inches(2.0), Inches(5.2), Inches(4.4))
    tf_l = tx_left.text_frame
    tf_l.word_wrap = True
    tf_l.margin_left = tf_l.margin_right = 0
    
    p = tf_l.paragraphs[0]
    p.text = "Infrastructure Foundation"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(16)
    
    techs = [
        ("Flutter & Dart SDK", "Targets PWA/Web, iOS, and Android from a unified, high-performance visual engine."),
        ("Cloud Firestore", "NoSQL real-time document database utilizing flat collections to optimize latency and access costs."),
        ("Firebase Authentication", "OAuth & email auth lifecycle management protecting staff and admin console entries."),
        ("Web-Safe Fallbacks", "Fallback configurations converting scan images to Base64 data URLs when native storage is unavailable.")
    ]
    
    for title, desc in techs:
        p_t = tf_l.add_paragraph()
        p_t.text = title
        p_t.font.name = 'Helvetica'
        p_t.font.size = Pt(14)
        p_t.font.bold = True
        p_t.font.color.rgb = SLATE_GREY
        p_t.space_before = Pt(8)
        
        p_d = tf_l.add_paragraph()
        p_d.text = desc
        p_d.font.name = 'Helvetica'
        p_d.font.size = Pt(12)
        p_d.font.color.rgb = SLATE_GREY
        p_d.space_after = Pt(8)

    # Right Box: State & Navigation
    add_card(slide, Inches(6.8), Inches(1.8), Inches(5.7), Inches(4.8), bg_color=WHITE)
    tx_right = slide.shapes.add_textbox(Inches(7.0), Inches(2.0), Inches(5.3), Inches(4.4))
    tf_r = tx_right.text_frame
    tf_r.word_wrap = True
    tf_r.margin_left = tf_r.margin_right = 0
    
    p = tf_r.paragraphs[0]
    p.text = "State & Device Management"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(16)
    
    libs = [
        ("Riverpod State Engine", "Manages unidirectional data flow, repository dependency injections, and reactive streams across app screens."),
        ("GoRouter Navigation", "Declarative, URL-driven routing system configured with shell layouts for clean bottom-navigation tab bars."),
        ("Image & Camera Plugins", "Native camera preview controllers, quick zoom controllers, and fast memory-allocated image cropping libraries.")
    ]
    
    for title, desc in libs:
        p_t = tf_r.add_paragraph()
        p_t.text = title
        p_t.font.name = 'Helvetica'
        p_t.font.size = Pt(14)
        p_t.font.bold = True
        p_t.font.color.rgb = SLATE_GREY
        p_t.space_before = Pt(8)
        
        p_d = tf_r.add_paragraph()
        p_d.text = desc
        p_d.font.name = 'Helvetica'
        p_d.font.size = Pt(12)
        p_d.font.color.rgb = SLATE_GREY
        p_d.space_after = Pt(8)

    # ----------------------------------------------------
    # SLIDE 7: Repository Architecture
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Clean Feature-First Architecture")
    
    # Left box: Architectural overview
    add_card(slide, Inches(0.8), Inches(1.8), Inches(4.8), Inches(4.8), bg_color=WHITE)
    tx_arch = slide.shapes.add_textbox(Inches(1.0), Inches(2.0), Inches(4.4), Inches(4.4))
    tf_a = tx_arch.text_frame
    tf_a.word_wrap = True
    tf_a.margin_left = tf_a.margin_right = 0
    
    p = tf_a.paragraphs[0]
    p.text = "Architecture Core"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(12)
    
    p_desc = tf_a.add_paragraph()
    p_desc.text = "AgroGrade is structured following clean coding principles, utilizing a feature-first approach. By segregating code into explicit functional domains rather than component types, the codebase scales modularly without horizontal sprawl."
    p_desc.font.name = 'Helvetica'
    p_desc.font.size = Pt(14)
    p_desc.font.color.rgb = SLATE_GREY
    p_desc.line_spacing = 1.3
    p_desc.space_after = Pt(12)
    
    p_feat = tf_a.add_paragraph()
    p_feat.text = "• Domain Separation: Isolates admin dashboard operations from staff/inspector features.\n\n• Core Isolation: Global utilities, routes, themes, and network services are centralized to prevent copy-paste leaks.\n\n• Unidirectional Flow: UI widgets listen to Riverpod providers, which call underlying data services."
    p_feat.font.name = 'Helvetica'
    p_feat.font.size = Pt(12)
    p_feat.font.color.rgb = SLATE_GREY

    # Right box: File Tree visualization
    add_card(slide, Inches(6.0), Inches(1.8), Inches(6.5), Inches(4.8), bg_color=DARK_GREEN)
    
    tx_tree = slide.shapes.add_textbox(Inches(6.2), Inches(2.0), Inches(6.1), Inches(4.4))
    tf_tree = tx_tree.text_frame
    tf_tree.word_wrap = True
    tf_tree.margin_left = tf_tree.margin_right = 0
    
    p = tf_tree.paragraphs[0]
    p.text = "Repository Directory Tree (lib/)"
    p.font.name = 'Courier New'
    p.font.size = Pt(16)
    p.font.bold = True
    p.font.color.rgb = MINT_GREEN
    p.space_after = Pt(12)
    
    tree_text = (
        "lib/\n"
        "├── core/                   # Global Singletons & Settings\n"
        "│   ├── providers/          # Riverpod State Providers\n"
        "│   ├── repositories/       # Business Logic & DB Queries\n"
        "│   ├── router/             # GoRouter Navigation Map\n"
        "│   ├── services/           # Raw Native SDK Wrappers\n"
        "│   └── theme/              # Color Palette & Font Styles\n"
        "├── features/               # Segmented App Features\n"
        "│   ├── admin/              # Management Dashboards\n"
        "│   ├── auth/               # Access Portals & Guard Notifiers\n"
        "│   └── staff/              # Camera Scanners & Scan History\n"
        "└── shared/                 # Common Models & Schemas\n"
        "    └── models/             # Inspection & Supplier Models"
    )
    
    p_t = tf_tree.add_paragraph()
    p_t.text = tree_text
    p_t.font.name = 'Courier New'
    p_t.font.size = Pt(13)
    p_t.font.color.rgb = WARM_CREAM
    p_t.line_spacing = 1.25

    # ----------------------------------------------------
    # SLIDE 8: Database Schema (Firestore)
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Firestore Schema & Relationships")
    
    # 3 horizontal columns for the main collections
    col_w = Inches(3.6)
    col_gap = Inches(0.4)
    col_start = Inches(0.8)
    
    collections = [
        ("users", "Authentication & Roles", [
            "uid [PK] (string)",
            "name (string)",
            "email (string)",
            "role (string: Admin/Staff)",
            "isActive (boolean)",
            "createdAt (timestamp)"
        ], FOREST_GREEN),
        ("suppliers", "Farm Registry Data", [
            "id [PK] (string)",
            "name (string)",
            "contactEmail (string)",
            "location (string)",
            "isActive (boolean)",
            "goodRate (float)",
            "totalInspections (int)",
            "createdAt (timestamp)"
        ], DARK_GREEN),
        ("inspections", "Telemetry Log Collection", [
            "id [PK] (string)",
            "staffId [FK] (string)",
            "staffName (string - denormalized)",
            "supplierId [FK] (string)",
            "supplierName (string - denormalized)",
            "fruit (string)",
            "grade (string: A+, A, B...)",
            "status (string)",
            "aiConfidence (float)",
            "imageUrl (string)",
            "timestamp (timestamp)"
        ], SLATE_GREY)
    ]
    
    for i, (name, purpose, fields, color) in enumerate(collections):
        x = col_start + i * (col_w + col_gap)
        
        add_card(slide, x, Inches(1.8), col_w, Inches(4.2), bg_color=WHITE)
        
        # Color bar indicator
        cbar = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, x, Inches(1.8), col_w, Inches(0.08))
        cbar.fill.solid()
        cbar.fill.fore_color.rgb = color
        cbar.line.fill.background()
        
        tx = slide.shapes.add_textbox(x + Inches(0.2), Inches(2.0), col_w - Inches(0.4), Inches(3.8))
        tf = tx.text_frame
        tf.word_wrap = True
        tf.margin_left = tf.margin_right = 0
        
        # Collection Title
        p = tf.paragraphs[0]
        p.text = f"/{name}"
        p.font.name = 'Courier New'
        p.font.size = Pt(18)
        p.font.bold = True
        p.font.color.rgb = color
        p.space_after = Pt(2)
        
        # Purpose
        p_purp = tf.add_paragraph()
        p_purp.text = purpose
        p_purp.font.name = 'Helvetica'
        p_purp.font.size = Pt(11)
        p_purp.font.italic = True
        p_purp.font.color.rgb = SLATE_GREY
        p_purp.space_after = Pt(12)
        
        # Fields List
        for field in fields:
            p_f = tf.add_paragraph()
            p_f.text = field
            p_f.font.name = 'Courier New'
            p_f.font.size = Pt(11)
            p_f.font.color.rgb = SLATE_GREY
            p_f.space_after = Pt(4)

    # Relationships Footer text
    tx_rel = slide.shapes.add_textbox(Inches(0.8), Inches(6.1), Inches(11.733), Inches(0.8))
    tf_rel = tx_rel.text_frame
    tf_rel.word_wrap = True
    p = tf_rel.paragraphs[0]
    p.text = "Data Design Note: Denormalization is intentionally leveraged (e.g., storing supplierName and staffName directly on inspections) to prevent document-join overhead, ensuring rapid UI history loads while minimizing Google Cloud Firestore operational costs."
    p.font.name = 'Helvetica'
    p.font.size = Pt(11)
    p.font.italic = True
    p.font.color.rgb = SLATE_GREY

    # ----------------------------------------------------
    # SLIDE 9: UI/UX Design System
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "UI/UX Design System")
    
    # Left: Color Blocks
    add_card(slide, Inches(0.8), Inches(1.8), Inches(5.6), Inches(4.8), bg_color=WHITE)
    tx_palette = slide.shapes.add_textbox(Inches(1.0), Inches(2.0), Inches(5.2), Inches(4.4))
    tf_pal = tx_palette.text_frame
    tf_pal.word_wrap = True
    tf_pal.margin_left = tf_pal.margin_right = 0
    
    p = tf_pal.paragraphs[0]
    p.text = "Color Palette"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(14)
    
    color_definitions = [
        ("Forest Green", "#1E3A2F", FOREST_GREEN, "Primary brand theme, headers, and major interaction states."),
        ("Mint Green", "#7DD3A1", MINT_GREEN, "Accents, successful grading states, and positive trend lines."),
        ("Slate Grey", "#334155", SLATE_GREY, "Subtitles, body copy text, and secondary UI iconography."),
        ("Warm Cream", "#F4F3ED", WARM_CREAM, "App scaffold background, cards, and modal backdrops.")
    ]
    
    for title, hex_val, col_rgb, desc in color_definitions:
        # Draw a small color preview block
        y_pos = Inches(2.6 + len(tf_pal.paragraphs) * 0.15)
        # Add to text frame instead for easier layout control
        p_c = tf_pal.add_paragraph()
        p_c.text = f"■ {title} ({hex_val})"
        p_c.font.name = 'Helvetica'
        p_c.font.size = Pt(14)
        p_c.font.bold = True
        p_c.font.color.rgb = col_rgb
        p_c.space_before = Pt(6)
        
        p_cd = tf_pal.add_paragraph()
        p_cd.text = desc
        p_cd.font.name = 'Helvetica'
        p_cd.font.size = Pt(11)
        p_cd.font.color.rgb = SLATE_GREY
        p_cd.space_after = Pt(4)

    # Right: Typography & Micro-interactions
    add_card(slide, Inches(6.8), Inches(1.8), Inches(5.7), Inches(4.8), bg_color=WHITE)
    tx_right = slide.shapes.add_textbox(Inches(7.0), Inches(2.0), Inches(5.3), Inches(4.4))
    tf_r = tx_right.text_frame
    tf_r.word_wrap = True
    tf_r.margin_left = tf_r.margin_right = 0
    
    p = tf_r.paragraphs[0]
    p.text = "Design Guidelines & Typography"
    p.font.name = 'Helvetica'
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = FOREST_GREEN
    p.space_after = Pt(14)
    
    specs = [
        ("Typography Hierarchy", "Custom Outfit / Inter Google Fonts setup. Heavy weights for numerical KPI tallies, clean sans-serif for forms and settings registers."),
        ("Micro-interactions", "Tactile tactile click feedback, smooth sliding cards, custom material progress indicator animations, and animated scanning line visual overlays."),
        ("Adaptive Layout", "Full responsive constraints supporting narrow aspect ratio mobile screen viewports alongside spacious widescreen web dashboard frames.")
    ]
    
    for title, desc in specs:
        p_t = tf_r.add_paragraph()
        p_t.text = title
        p_t.font.name = 'Helvetica'
        p_t.font.size = Pt(14)
        p_t.font.bold = True
        p_t.font.color.rgb = FOREST_GREEN
        p_t.space_before = Pt(8)
        
        p_d = tf_r.add_paragraph()
        p_d.text = desc
        p_d.font.name = 'Helvetica'
        p_d.font.size = Pt(12)
        p_d.font.color.rgb = SLATE_GREY
        p_d.space_after = Pt(8)

    # ----------------------------------------------------
    # SLIDE 10: Development Guidelines
    # ----------------------------------------------------
    slide = prs.slides.add_slide(blank_slide_layout)
    add_slide_header(slide, "Development Guidelines")
    
    # Three column rules
    col_w = Inches(3.6)
    col_gap = Inches(0.4)
    col_start = Inches(0.8)
    
    rules = [
        ("Version Management", "Rules for modifications", [
            "Every code modification must bump the version and build details.",
            "Update major.minor.patch+build in 'pubspec.yaml'.",
            "Update displayed version footer in 'login_screen.dart' using the structure: 'v[Version] · Build [Date].[BuildNumber]'."
        ], FOREST_GREEN),
        ("Mandatory Log Console", "Interaction audit logs", [
            "All buttons, forms, and network requests must write output logs.",
            "Use Flutter's 'debugPrint()' instead of raw stdout prints.",
            "Format logs using strict prefix formats: '[ComponentName/ScreenName] Action: User clicked...'"
        ], DARK_GREEN),
        ("Asynchronous Integrity", "Error mitigation practices", [
            "Wrap all network actions, API requests, and DB writes in try-catch structures.",
            "Provide clean error explanations to the end-user via 'ScaffoldMessenger' dialogs.",
            "Ensure the app never crashes or enters locked loops during connectivity dropouts."
        ], SLATE_GREY)
    ]
    
    for i, (title, subtitle, points, color) in enumerate(rules):
        x = col_start + i * (col_w + col_gap)
        
        add_card(slide, x, Inches(1.8), col_w, Inches(4.8), bg_color=WHITE)
        
        # Colored Title Header on the Card
        hdr_shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, x, Inches(1.8), col_w, Inches(0.8))
        hdr_shape.fill.solid()
        hdr_shape.fill.fore_color.rgb = color
        hdr_shape.line.fill.background()
        
        # Header text
        tx_hdr = slide.shapes.add_textbox(x, Inches(1.9), col_w, Inches(0.6))
        tf_hdr = tx_hdr.text_frame
        tf_hdr.word_wrap = True
        
        p = tf_hdr.paragraphs[0]
        p.alignment = PP_ALIGN.CENTER
        p.text = title
        p.font.name = 'Helvetica'
        p.font.size = Pt(17)
        p.font.bold = True
        p.font.color.rgb = WHITE
        
        # Card Body text
        tx_body = slide.shapes.add_textbox(x + Inches(0.2), Inches(2.8), col_w - Inches(0.4), Inches(3.6))
        tf_body = tx_body.text_frame
        tf_body.word_wrap = True
        tf_body.margin_left = tf_body.margin_right = 0
        
        for pt in points:
            p_b = tf_body.add_paragraph()
            p_b.text = f"• {pt}"
            p_b.font.name = 'Helvetica'
            p_b.font.size = Pt(12)
            p_b.font.color.rgb = SLATE_GREY
            p_b.space_after = Pt(8)
            
    # Save the presentation
    output_path = "/Users/mac/Documents/GitHub/AgroGrade/AgroGrade_Project_Overview.pptx"
    prs.save(output_path)
    print(f"Presentation saved successfully to: {output_path}")

if __name__ == "__main__":
    create_presentation()
