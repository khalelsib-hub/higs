# Graph Report - higs  (2026-12-18)

## Corpus Check
- 54 files · ~86,426 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 430 nodes · 579 edges · 38 communities (33 shown, 5 thin omitted)
- Extraction: 87% EXTRACTED · 12% INFERRED · 1% AMBIGUOUS · INFERRED: 69 edges (avg confidence: 0.84)
- Token cost: 924,609 input · 0 output

## Community Hubs (Navigation)
- Video Scripts & Generation Models
- App Cover Composition
- Worker Security Hardening
- Generated Asset Kit
- Durable Object Containers
- Auth Boundary
- Generation Job Clients
- Design Recipe Rules
- Wow Effect Catalog
- Marketing Studio Ads
- Image-to-Code Fidelity
- Frontend Taste Rules
- Scroll-Scrub React Layout
- FNF React Hooks
- Soul ID Training
- Cinema Hero Scroll Video
- Website Build Flow
- FNF SDK Backend Contract
- Threat Model
- Scroll Video Encoding
- Cover Animation
- Design Brief & Tiers
- Motion & SSR Safety
- Scroll-Scrub Runtime Loop
- Security Audit Checklist
- Wow Maker Toolkit
- Channel Banner Art
- Design Dials & Layout
- Generation Feed Rendering
- Profile Picture Art
- Media Uploads
- Character References
- Scroll-Scrub Segments
- Forbidden Animations
- Redesign Protocol
- SEO & Worker Constraints

## God Nodes (most connected - your core abstractions)
1. `Skill: FNF SDK` - 21 edges
2. `Wow Catalog (Tier-1 techniques)` - 18 edges
3. `ScrollScrub` - 16 edges
4. `higgsfield-websites Skill (router)` - 15 edges
5. `App Flow reference` - 15 edges
6. `higgsfield-generate Skill` - 14 edges
7. `Skill: Auth Boundary` - 14 edges
8. `Skill: FNF React` - 14 edges
9. `App Layouts reference` - 12 edges
10. `App Cover + OG image reference` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Higgsfield video-explainer Workflow` --conceptually_related_to--> `Workflow Generation (draw_to_video, reframe)`  [AMBIGUOUS]
  scripts/hook-formula-script.md → .agents/skills/higgsfield-generate/references/workflows.md
- `Transcript: Ancient Humans Night (rendered blocks 1-3)` --shares_data_with--> `Script: What Did Ancient Humans Really Do at Night?`  [INFERRED]
  graphify-out/transcripts/ancient-humans-night.txt → scripts/hook-formula-script.md
- `ScrollScrub` --conceptually_related_to--> `Forbidden Animation Patterns (no window scroll listener)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/scroll-scrub-asset-react.md → .agents/skills/higgsfield-websites/references/design-taste-frontend.md
- `requireCurrentUser() Server Auth Guard` --semantically_similar_to--> `OWASP Top 10 Checklist`  [INFERRED] [semantically similar]
  .agents/skills/higgsfield-websites/references/auth.md → .agents/skills/higgsfield-websites/references/security.md
- `Transcript: Ancient Humans Night (rendered blocks 1-3)` --references--> `scripts/ancient-humans-night.mp4`  [INFERRED]
  graphify-out/transcripts/ancient-humans-night.txt → scripts/hook-formula-script.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Higgsfield skill family with mutual NOT-for routing** — _agents_skills_higgsfield_generate_skill_higgsfield_generate, _agents_skills_higgsfield_soul_id_skill_higgsfield_soul_id, _agents_skills_higgsfield_product_photoshoot_skill_higgsfield_product_photoshoot, _agents_skills_higgsfield_marketplace_cards_skill_higgsfield_marketplace_cards [EXTRACTED 1.00]
- **Marketing Studio building blocks (avatars, products, hooks/settings, ad references, brand kits, modes)** — _agents_skills_higgsfield_generate_skill_marketing_studio, _agents_skills_higgsfield_generate_references_marketing_avatars_avatars, _agents_skills_higgsfield_generate_references_marketing_products_products, _agents_skills_higgsfield_generate_references_marketing_setup_items_hooks_settings, _agents_skills_higgsfield_generate_references_marketing_ad_references_ad_references, _agents_skills_higgsfield_generate_references_marketing_brand_kits_brand_kits, _agents_skills_higgsfield_generate_references_marketing_modes_modes [EXTRACTED 1.00]
- **Faceless narrated short scripts rendered via Higgsfield** — scripts_hook_formula_script_ancient_humans_night, scripts_dangerous_creature_blocks_script, scripts_mantis_shrimp_short_script, scripts_hook_formula_script_rest_feels_like_a_crime [INFERRED 0.85]
- **Website build pipeline: brief -> boards -> build-to-boards -> motion -> mechanical gate -> deploy** — _agents_skills_higgsfield_websites_references_website_flow_design_brief, _agents_skills_higgsfield_websites_references_reference_boards_per_section_boards, _agents_skills_higgsfield_websites_references_image_to_code_image_to_code, _agents_skills_higgsfield_websites_references_website_flow_motion_pass, _agents_skills_higgsfield_websites_references_review_rubric_mechanical_gate, _agents_skills_higgsfield_websites_references_website_flow_deploy_phase [EXTRACTED 1.00]
- **App generation critical path: auth -> adapter -> confirm/submit -> render** — _agents_skills_higgsfield_websites_references_app_quickstart_api_user_route, _agents_skills_higgsfield_websites_references_app_quickstart_sdk_clients, _agents_skills_higgsfield_websites_references_app_flow_confirmation_gate, _agents_skills_higgsfield_websites_references_app_quickstart_safesubmit, _agents_skills_higgsfield_websites_references_app_quickstart_result_selectors [EXTRACTED 1.00]
- **Publish gate feed-card assets (cover, OG capsule, cover video)** — _agents_skills_higgsfield_websites_skill_cover_metadata_build_step, _agents_skills_higgsfield_websites_references_app_cover_app_cover, _agents_skills_higgsfield_websites_references_app_cover_compose_cover_py, _agents_skills_higgsfield_websites_references_cover_animator_end_frame_reveal, _agents_skills_higgsfield_websites_references_website_flow_publish_hard_gate [INFERRED 0.85]
- **A4 Seam-Locked Scroll Scrub Pipeline (spec, ffmpeg helper, React controller, CSS contract)** — _agents_skills_higgsfield_websites_references_scroll_scrub_a4_seam_locked_scroll_scrub, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_video_scroll_scrub_video_sh, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_scrollscrub, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_css_scroll_scrub_css, _agents_skills_higgsfield_websites_references_asset_system_cinema_hero_scrub [EXTRACTED 1.00]
- **Container Job Lifecycle (DO boot, monitor, per-job server, token hop, idle stop)** — _agents_skills_higgsfield_websites_references_containers_appcontainer, _agents_skills_higgsfield_websites_references_containers_bootandstart, _agents_skills_higgsfield_websites_references_containers_tick, _agents_skills_higgsfield_websites_references_containers_stopifidle, _agents_skills_higgsfield_websites_references_containers_container_server, _agents_skills_higgsfield_websites_references_containers_container_token [EXTRACTED 1.00]
- **ScrollScrub RAF Runtime Loop (layout, readScroll, loadClip, updateVideos, unloadClip)** — _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_layout, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_readscroll, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_loadclip, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_updatevideos, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_unloadclip [EXTRACTED 1.00]
- **Authenticated SDK Generation Flow** — _agents_skills_higgsfield_websites_references_auth_api_user_route, _agents_skills_higgsfield_websites_references_auth_requirecurrentuser, _agents_skills_higgsfield_websites_references_fnf_sdk_submission_confirmation_gate, _agents_skills_higgsfield_websites_references_fnf_sdk_generate_server_fn, _agents_skills_higgsfield_websites_references_fnf_react_usegenerationrun, _agents_skills_higgsfield_websites_references_fnf_sdk_higgsfieldgenerationcard [INFERRED 0.85]
- **Pre-Deploy Quality Gate (Security + SEO audits)** — _agents_skills_higgsfield_websites_references_security_web_audit, _agents_skills_higgsfield_websites_references_security_owasp_top_10_checklist, _agents_skills_higgsfield_websites_references_seo_seo_audit [EXTRACTED 1.00]
- **Media Upload to MediaRef Pipeline** — _agents_skills_higgsfield_websites_references_fnf_sdk_strict_media_upload_contract, _agents_skills_higgsfield_websites_references_fnf_sdk_api_media_upload_route, _agents_skills_higgsfield_websites_references_fnf_sdk_createmediaclient, _agents_skills_higgsfield_websites_references_fnf_react_useattachments, _agents_skills_higgsfield_websites_references_fnf_sdk_createjobclient [EXTRACTED 1.00]
- **Late-night sleepless reflection narrative** — scripts_channel_banner_night_sleep_theme, scripts_channel_banner_time_passing_motif, scripts_channel_banner_reflection_writing_theme [INFERRED 0.75]

## Communities (38 total, 5 thin omitted)

### Community 0 - "Video Scripts & Generation Models"
Cohesion: 0.05
Nodes (46): Media Inputs Reference, Media Roles by Model Family, Path-or-UUID Media Auto-upload, Aspect Ratios and Durations per Model, Model Catalog, Prompt Engineering Guide, higgsfield generate cost, Higgsfield Generate Troubleshooting (+38 more)

### Community 1 - "App Cover Composition"
Cohesion: 0.05
Nodes (29): App Cover + OG image reference, compose_cover.py script, Higgsfield cover brand style (lime frame, capsule, display type), compose_cover.main(), Hosted OG reference covers ref_01..ref_11, Stadium capsule OG mask, App Flow reference, How to build an app (8 steps) (+21 more)

### Community 2 - "Worker Security Hardening"
Cohesion: 0.07
Nodes (22): applySecurityHeaders() (security-headers.server.ts), safeCompare() Timing-Safe Comparison, Webhook Replay / Forgery, app/src/app-meta.json Page Metadata, Canonical URL Pattern (https://<slug>.higgsfield.app/<path>), Cover Video (og_video_url), Entity SEO, FAQ Component + FAQPage Schema (+14 more)

### Community 3 - "Generated Asset Kit"
Cohesion: 0.08
Nodes (21): Spectacle-Tier 3D Subject (multi_image_to_3d GLB), Custom Generated Icon Set, Head Kit (favicon/manifest/meta set), Hero Visual (2 candidates, interaction pair), image_background_remover (job type), OG Image (1200x630 per route), Dark Mode Protocol (dual-mode by default), tasteskill: Anti-Slop Frontend Skill (+13 more)

### Community 4 - "Durable Object Containers"
Cohesion: 0.12
Nodes (16): AppContainer (Durable Object Container), AppContainer.bootAndStart(), container/server.mjs (per-job Map, /start, /status), Container Token (container to website hop), Long Jobs Pattern (kickoff fast, persist+poll, keep-alive, deadline), Container Manifest Opt-In, AppContainer.stopIfIdle(), AppContainer.tick() Monitor (+8 more)

### Community 5 - "Auth Boundary"
Cohesion: 0.20
Nodes (11): /api/user Browser-Safe Proxy Route, Auth Anti-Patterns, Skill: Auth Boundary, /__auth/login?return= Login Navigation, /__auth/logout?return= Logout Navigation, downloadAuthenticatedFile() Blob Download Helper, fetchCurrentUser(), GET https://fnf.internal/user (server-only profile) (+3 more)

### Community 6 - "Generation Job Clients"
Cohesion: 0.19
Nodes (10): useGenerationRun, createJobClient, createProfileClient, createWorkflowPlatformAdapter (fnf.internal), fnf.internal Method Contract, Skill: FNF SDK, generate createServerFn (POST), Mandatory Generation Website Checklist (+2 more)

### Community 7 - "Design Recipe Rules"
Cohesion: 0.19
Nodes (6): Design Recipe (craft floor), CTA garment catalog (rationed trio), Anti-convergence ledger honored check (9d), CTA integrity + bespoke chrome check (9), Head kit complete check (5b), §A Mechanical gate (pre-deploy grep checklist)

### Community 8 - "Wow Effect Catalog"
Cohesion: 0.15
Nodes (13): A1 Single-shot hero scrub, A2 Long-form chaptered scrub, A3 Product turntable, B1 Cutout parallax rig, B2 Grade-shift interaction pair, B3 3D subject scene, C1 Displacement/liquid hover, C2 Particle dissolve (+5 more)

### Community 9 - "Marketing Studio Ads"
Cohesion: 0.28
Nodes (12): Marketing Studio Ad References, Ad Reference Polling Loop (queued -> completed), Marketing Avatars (preset vs custom), Marketing Studio Brand Kits, Ad Formats (mandatory --format-id), DTC Ads Engine (dtc-ads generate), Marketing Studio Modes, Marketing Products (URL fetch vs manual, webproducts) (+4 more)

### Community 10 - "Image-to-Code Fidelity"
Cohesion: 0.18
Nodes (7): gpt_image_2 model, Design drift failure mode, Image-to-Code (Phase 3), One horizontal design board per section, Reference Boards (Phase 1), Website phased pipeline (intake to deploy), Bespoke AI asset generation pipeline

### Community 11 - "Frontend Taste Rules"
Cohesion: 0.20
Nodes (6): AI Tells (Forbidden Patterns), Block Library Contract, HorizontalPan, Final Pre-Flight Check, Reference Vocabulary (pattern names), StickyStack

### Community 12 - "Scroll-Scrub React Layout"
Cohesion: 0.22
Nodes (9): data-video-painted Poster Hide Rule, scroll-scrub.css Layout Contract, --ss-* CSS Custom Properties, jumpToSection() Controller, layout(), ScrollScrub, ScrollScrubTheme, unloadClip() (+1 more)

### Community 13 - "FNF React Hooks"
Cohesion: 0.22
Nodes (9): Skill: FNF React, FnfProvider, Provider Hooks (useFnf, useFnfJobClient, useFnfLlmClient, ...), Query Option Factories (jobsFeedQueryOptions, costQueryOptions, ...), useFnfWirePreview / getWirePreview, useSwitchWorkspaceMutation, createLlmClient (LLM chat/text, app-only), createRealtimeClient (Realtime Image Editing & Custom Styles) (+1 more)

### Community 14 - "Soul ID Training"
Cohesion: 0.27
Nodes (10): Higgsfield Soul 2.0 (text2image_soul_v2), Soul Photo Guide, Soul Troubleshooting, Training Failed Error, Higgsfield CLI Bootstrap (install + auth login), higgsfield-soul-id Skill, Basic+ Paid Plan Requirement, Soul Character (identity model, reference_id) (+2 more)

### Community 15 - "Cinema Hero Scroll Video"
Cohesion: 0.20
Nodes (7): Ambient Loop Fallback, Cinema-Tier Hero Scroll-Scrub Video, seedance_2_0 (video job type), A4 Seam-Locked Scroll Scrub, Architecture A - Continuous Forward Flight, Architecture B - Diorama Dives plus Aerial Connectors, bounds action (first/last frame extraction)

### Community 16 - "Website Build Flow"
Cohesion: 0.20
Nodes (9): No Higgsfield branding on website builds check (9c), Review Rubric (Phase 5), app/app.manifest.json infra declaration, Supercomputer Design mode inspector, Website Flow reference, Higgsfield CLI (higgsfield website ...), higgsfield-websites Skill (router), React 19 + TanStack Start SSR Cloudflare Worker (+1 more)

### Community 17 - "FNF SDK Backend Contract"
Cohesion: 0.25
Nodes (7): Submission confirmation gate (confirmation_rejected), createWorkflowPlatformAdapter (@higgsfield/fnf/workflow-platform), fnf SDK (@higgsfield/fnf), Higgsfield auth contract (/api/user, /__auth/login, /__auth/logout), /api/user proxy route (preserve status + body), jobs.safeSubmit error-code branching, SDK clients (createJobClient / createMediaClient / createProfileClient)

### Community 18 - "Threat Model"
Cohesion: 0.22
Nodes (9): Asset Classification, Attacker Model, Entry Point Inventory, IDOR via Predictable Resource IDs, Privilege Escalation via Client State, SSRF via Server Function, Test Data Contamination (Live D1), Threat Model (+1 more)

### Community 19 - "Scroll Video Encoding"
Cohesion: 0.29
Nodes (7): A4 Pre-Delivery QA, desktop encode action (CRF 20, GOP 8), mobile encode action (720p, CRF 23, GOP 4), poster action (first frame of encoded clip), scroll-scrub-video.sh (ffmpeg helper), Aggregate Delivery Byte Budget (32/16 MiB), Direct MP4 Scrub Encoding (desktop/mobile, GOP)

### Community 20 - "Cover Animation"
Cohesion: 0.29
Nodes (6): Cover Animator reference (og_video_url), End-frame reveal trick (--end-image), ~5s reveal beats (scene alive, text entrance, settle), seedance_2_0 video model, A4 seam-locked scroll scrub check (9e), A4 Seam-locked scroll scrub

### Community 21 - "Design Brief & Tiers"
Cohesion: 0.33
Nodes (4): Combinatorial pick (theme, background, type, hero, section system, components, spine, second-read), Narrative / concept spine, Delivery tier (editorial / cinema / spectacle), Phase 0 design brief (app/design-brief.md)

### Community 22 - "Motion & SSR Safety"
Cohesion: 0.29
Nodes (5): Screenshot-safe reveals check (9b), Phase 4 motion pass (Lenis + GSAP ScrollTrigger bridge), Pin-spacer trap, ClientOnly component, SSR tags [S] / [C] / [W]

### Community 23 - "Scroll-Scrub Runtime Loop"
Cohesion: 0.29
Nodes (5): loadClip() (Blob fetch + video node), primeVideo() (iOS priming), readScroll(), CSP media-src blob: Requirement, A4 Runtime Requirements

### Community 24 - "Security Audit Checklist"
Cohesion: 0.33
Nodes (6): SDK Observability (safe metadata only), Insecure Defaults / Fail-Open Check, OWASP Top 10 Checklist, React-Specific Checks (dangerouslySetInnerHTML, href, iframe), Security Reference, Web Audit (pre-deploy security gate)

### Community 25 - "Wow Maker Toolkit"
Cohesion: 0.33
Nodes (5): Component & block registries (shadcn, Magic UI, Cult UI, Tailark, ...), Framework toolkit (motion, gsap, lenis, three/R3F, ...), Scroll-scrub film effect, Signature effect patterns (§2), Wow Maker (ingredient directory)

### Community 26 - "Channel Banner Art"
Cohesion: 0.40
Nodes (5): Channel Banner Illustration, Hand-Drawn Stick Figure Sketch Style, Night / Sleep Theme (moon, stars, ZZZ, sleepless figure in bed), Reflection / Writing / Reading Theme (scroll writing, open book, candlelight contemplation), Time Passing Motif (hourglass, wall clock at 4 o'clock)

### Community 27 - "Design Dials & Layout"
Cohesion: 0.40
Nodes (4): Brief to Design System Map, Layout Discipline Hard Rules (hero fit, eyebrow restraint, zigzag cap), Apple Liquid Glass Honest Web Approximation, Three Dials (DESIGN_VARIANCE / MOTION_INTENSITY / VISUAL_DENSITY)

### Community 28 - "Generation Feed Rendering"
Cohesion: 0.50
Nodes (5): Generation Feed and Preview Rendering, prependGenerations / applyGenerations / flattenFeedPages, Generation Result Rendering Contract, SDK Selectors (getPreviewUrl, getRawUrl, getMediaType, getJobPhase, hasResult, isTerminalJobStatus), HiggsfieldGenerationCard

### Community 29 - "Profile Picture Art"
Cohesion: 0.67
Nodes (4): Hand-Drawn Doodle Art Style, Meditating Stick Figure Character, Moon and Star Thought Bubble (Sleep/Night Motif), Profile Picture (Meditating Stick Figure Avatar)

### Community 30 - "Media Uploads"
Cohesion: 0.67
Nodes (3): useAttachments, POST /api/media/upload Route, createMediaClient

### Community 31 - "Character References"
Cohesion: 0.67
Nodes (3): createCharacterClient, createReferenceClient (Elements), Elements and Custom-Reference Character Training

### Community 32 - "Scroll-Scrub Segments"
Cohesion: 0.67
Nodes (3): buildSegments(), ScrollScrubConnector, ScrollScrubScene

## Ambiguous Edges - Review These
- `Higgsfield video-explainer Workflow` → `Workflow Generation (draw_to_video, reframe)`  [AMBIGUOUS]
  scripts/hook-formula-script.md · relation: conceptually_related_to
- `Asset Coherence Check` → `Image and Visual Asset Strategy (gen-tool first)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md · relation: conceptually_related_to
- `ScrollScrub` → `Forbidden Animation Patterns (no window scroll listener)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/scroll-scrub-asset-react.md · relation: conceptually_related_to
- `Higgsfield Integration Rules (no restyle, no header, always dark)` → `Dark Mode Protocol (dual-mode by default)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md · relation: conceptually_related_to
- `Durable Objects Export Rule` → `AppContainer (Durable Object Container)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/runtime-and-infra.md · relation: conceptually_related_to

## Knowledge Gaps
- **109 isolated node(s):** `@Zenn0009 YouTube Channel`, `A. Roger Ekirch`, `Channel Name & Video Metadata`, `Humans as Most Dangerous Creature (thesis)`, `Megafauna Extinction (Australia, Americas)` (+104 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 167 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `higgsfield-websites Skill (router)` connect `Website Build Flow` to `App Cover Composition`, `Design Recipe Rules`, `Wow Effect Catalog`, `Image-to-Code Fidelity`, `Cover Animation`, `Wow Maker Toolkit`?**
  _High betweenness centrality (0.048) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `ScrollScrub` (e.g. with `No useState for Continuous Input Values` and `StickyStack`) actually correct?**
  _`ScrollScrub` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `@Zenn0009 YouTube Channel`, `A. Roger Ekirch`, `Channel Name & Video Metadata` to the rest of the system?**
  _109 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Video Scripts & Generation Models` be split into smaller, more focused modules?**
  _Cohesion score 0.05021173623714459 - nodes in this community are weakly interconnected._
- **Why does `Wow Catalog (Tier-1 techniques)` connect `Wow Effect Catalog` to `Website Build Flow`, `Cover Animation`, `Design Brief & Tiers`, `Design Recipe Rules`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Higgsfield video-explainer Workflow` and `Workflow Generation (draw_to_video, reframe)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Asset Coherence Check` and `Image and Visual Asset Strategy (gen-tool first)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._