# Graph Report - higs  (2026-12-18)

## Corpus Check
- 54 files · ~86,483 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 1 file(s) not represented in the graph (top: (none) 1)

## Summary
- 433 nodes · 598 edges · 32 communities (28 shown, 4 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 1% AMBIGUOUS · INFERRED: 75 edges (avg confidence: 0.84)
- Token cost: 98,088 input · 0 output

## Community Hubs (Navigation)
- Frontend Taste Rules
- Scroll-Scrub React Layout
- Design Dials & Layout
- Redesign Protocol
- Generated Asset Kit
- Video Scripts & Generation Models
- App Cover Composition
- Auth Boundary
- Image-to-Code Fidelity
- FNF React Hooks
- Soul ID Training
- Website Build Flow
- FNF SDK Backend Contract
- Threat Model
- Cover Animation
- Design Brief & Tiers
- Motion & SSR Safety
- Wow Maker Toolkit
- Channel Banner Art
- Generation Feed Rendering
- Generation Job Clients
- Profile Picture Art
- Character References
- SEO & Worker Constraints
- Worker Security Hardening
- Durable Object Containers
- FNF SDK & Media Clients
- Design Recipe Rules
- Wow Effect Catalog
- Marketing Studio Ads

## God Nodes (most connected - your core abstractions)
1. `Skill: FNF SDK` - 21 edges
2. `Wow Catalog (Tier-1 techniques)` - 18 edges
3. `ScrollScrub` - 16 edges
4. `App Flow reference` - 15 edges
5. `higgsfield-websites Skill (router)` - 15 edges
6. `higgsfield-generate Skill` - 14 edges
7. `Skill: Auth Boundary` - 14 edges
8. `Skill: FNF React` - 14 edges
9. `App Cover + OG image reference` - 12 edges
10. `App Layouts reference` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Transcript: Ancient Humans Night (rendered blocks 1-3)` --shares_data_with--> `Script: What Did Ancient Humans Really Do at Night? (It Wasn't Sleep)`  [INFERRED]
  graphify-out/transcripts/ancient-humans-night.txt → scripts/hook-formula-script.md
- `Transcript: Ancient Humans Night (rendered blocks 1-3)` --references--> `scripts/ancient-humans-night.mp4`  [INFERRED]
  graphify-out/transcripts/ancient-humans-night.txt → scripts/hook-formula-script.md
- `requireCurrentUser() Server Auth Guard` --semantically_similar_to--> `OWASP Top 10 Checklist`  [INFERRED] [semantically similar]
  .agents/skills/higgsfield-websites/references/auth.md → .agents/skills/higgsfield-websites/references/security.md
- `StickyStack` --semantically_similar_to--> `ScrollScrub`  [INFERRED] [semantically similar]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md → .agents/skills/higgsfield-websites/references/scroll-scrub-asset-react.md
- `No useState for Continuous Input Values` --semantically_similar_to--> `ScrollScrub`  [INFERRED] [semantically similar]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md → .agents/skills/higgsfield-websites/references/scroll-scrub-asset-react.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **A4 Seam-Locked Scroll Scrub Pipeline (spec, ffmpeg helper, React controller, CSS contract)** — _agents_skills_higgsfield_websites_references_scroll_scrub_a4_seam_locked_scroll_scrub, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_video_scroll_scrub_video_sh, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_scrollscrub, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_css_scroll_scrub_css, _agents_skills_higgsfield_websites_references_asset_system_cinema_hero_scrub [EXTRACTED 1.00]
- **App generation critical path: auth -> adapter -> confirm/submit -> render** — _agents_skills_higgsfield_websites_references_app_quickstart_api_user_route, _agents_skills_higgsfield_websites_references_app_quickstart_sdk_clients, _agents_skills_higgsfield_websites_references_app_flow_confirmation_gate, _agents_skills_higgsfield_websites_references_app_quickstart_safesubmit, _agents_skills_higgsfield_websites_references_app_quickstart_result_selectors [EXTRACTED 1.00]
- **Container Job Lifecycle (DO boot, monitor, per-job server, token hop, idle stop)** — _agents_skills_higgsfield_websites_references_containers_appcontainer, _agents_skills_higgsfield_websites_references_containers_bootandstart, _agents_skills_higgsfield_websites_references_containers_tick, _agents_skills_higgsfield_websites_references_containers_stopifidle, _agents_skills_higgsfield_websites_references_containers_container_server, _agents_skills_higgsfield_websites_references_containers_container_token [EXTRACTED 1.00]
- **Higgsfield skill family with mutual NOT-for routing** — _agents_skills_higgsfield_generate_skill_higgsfield_generate, _agents_skills_higgsfield_soul_id_skill_higgsfield_soul_id, _agents_skills_higgsfield_product_photoshoot_skill_higgsfield_product_photoshoot, _agents_skills_higgsfield_marketplace_cards_skill_higgsfield_marketplace_cards [EXTRACTED 1.00]
- **Marketing Studio building blocks (avatars, products, hooks/settings, ad references, brand kits, modes)** — _agents_skills_higgsfield_generate_skill_marketing_studio, _agents_skills_higgsfield_generate_references_marketing_avatars_avatars, _agents_skills_higgsfield_generate_references_marketing_products_products, _agents_skills_higgsfield_generate_references_marketing_setup_items_hooks_settings, _agents_skills_higgsfield_generate_references_marketing_ad_references_ad_references, _agents_skills_higgsfield_generate_references_marketing_brand_kits_brand_kits, _agents_skills_higgsfield_generate_references_marketing_modes_modes [EXTRACTED 1.00]
- **Media Upload to MediaRef Pipeline** — _agents_skills_higgsfield_websites_references_fnf_sdk_strict_media_upload_contract, _agents_skills_higgsfield_websites_references_fnf_sdk_api_media_upload_route, _agents_skills_higgsfield_websites_references_fnf_sdk_createmediaclient, _agents_skills_higgsfield_websites_references_fnf_react_useattachments, _agents_skills_higgsfield_websites_references_fnf_sdk_createjobclient [EXTRACTED 1.00]
- **Pre-Deploy Quality Gate (Security + SEO audits)** — _agents_skills_higgsfield_websites_references_security_web_audit, _agents_skills_higgsfield_websites_references_security_owasp_top_10_checklist, _agents_skills_higgsfield_websites_references_seo_seo_audit [EXTRACTED 1.00]
- **Five hook-formula moves** — scripts_hook_formula_script_universal_claim, scripts_hook_formula_script_parenthetical_payoff_tag, scripts_hook_formula_script_second_person_pivot, scripts_hook_formula_script_short_blunt_sentences, scripts_hook_formula_script_escalate_reveal_resolve [EXTRACTED 1.00]
- **ScrollScrub RAF Runtime Loop (layout, readScroll, loadClip, updateVideos, unloadClip)** — _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_layout, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_readscroll, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_loadclip, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_updatevideos, _agents_skills_higgsfield_websites_references_scroll_scrub_asset_react_unloadclip [EXTRACTED 1.00]
- **Website build pipeline: brief -> boards -> build-to-boards -> motion -> mechanical gate -> deploy** — _agents_skills_higgsfield_websites_references_website_flow_design_brief, _agents_skills_higgsfield_websites_references_reference_boards_per_section_boards, _agents_skills_higgsfield_websites_references_image_to_code_image_to_code, _agents_skills_higgsfield_websites_references_website_flow_motion_pass, _agents_skills_higgsfield_websites_references_review_rubric_mechanical_gate, _agents_skills_higgsfield_websites_references_website_flow_deploy_phase [EXTRACTED 1.00]
- **Late-night sleepless reflection narrative** — scripts_channel_banner_night_sleep_theme, scripts_channel_banner_time_passing_motif, scripts_channel_banner_reflection_writing_theme [INFERRED 0.75]
- **Publish gate feed-card assets (cover, OG capsule, cover video)** — _agents_skills_higgsfield_websites_skill_cover_metadata_build_step, _agents_skills_higgsfield_websites_references_app_cover_app_cover, _agents_skills_higgsfield_websites_references_app_cover_compose_cover_py, _agents_skills_higgsfield_websites_references_cover_animator_end_frame_reveal, _agents_skills_higgsfield_websites_references_website_flow_publish_hard_gate [INFERRED 0.85]
- **Ancient-humans-night render pipeline** — scripts_hook_formula_script_ancient_humans_night, scripts_hook_formula_script_block_by_block_video_build, _agents_skills_higgsfield_generate_skill_gemini_omni, scripts_hook_formula_script_whiteboard_doodle_style, scripts_hook_formula_script_ancient_humans_night_mp4 [INFERRED 0.85]
- **Authenticated SDK Generation Flow** — _agents_skills_higgsfield_websites_references_auth_api_user_route, _agents_skills_higgsfield_websites_references_auth_requirecurrentuser, _agents_skills_higgsfield_websites_references_fnf_sdk_submission_confirmation_gate, _agents_skills_higgsfield_websites_references_fnf_sdk_generate_server_fn, _agents_skills_higgsfield_websites_references_fnf_react_usegenerationrun, _agents_skills_higgsfield_websites_references_fnf_sdk_higgsfieldgenerationcard [INFERRED 0.85]

## Communities (32 total, 4 thin omitted)

### Community 12 - "Frontend Taste Rules"
Cohesion: 0.20
Nodes (6): HorizontalPan, StickyStack, AI Tells (Forbidden Patterns), Block Library Contract, Final Pre-Flight Check, Reference Vocabulary (pattern names)

### Community 2 - "Scroll-Scrub React Layout"
Cohesion: 0.07
Nodes (29): RevealStagger, data-video-painted Poster Hide Rule, scroll-scrub.css Layout Contract, --ss-* CSS Custom Properties, buildSegments(), jumpToSection() Controller, layout(), loadClip() (Blob fetch + video node) (+21 more)

### Community 23 - "Design Dials & Layout"
Cohesion: 0.40
Nodes (4): Apple Liquid Glass Honest Web Approximation, Brief to Design System Map, Layout Discipline Hard Rules (hero fit, eyebrow restraint, zigzag cap), Three Dials (DESIGN_VARIANCE / MOTION_INTENSITY / VISUAL_DENSITY)

### Community 4 - "Generated Asset Kit"
Cohesion: 0.07
Nodes (24): Dark Mode Protocol (dual-mode by default), Icon Library Policy (Phosphor first, no hand-rolled SVG), Image and Visual Asset Strategy (gen-tool first), Performance and Accessibility Guardrails (transform/opacity, reduced motion, CWV), tasteskill: Anti-Slop Frontend Skill, Spectacle-Tier 3D Subject (multi_image_to_3d GLB), Ambient Loop Fallback, Cinema-Tier Hero Scroll-Scrub Video (+16 more)

### Community 0 - "Video Scripts & Generation Models"
Cohesion: 0.06
Nodes (46): Media Roles by Model Family, Path-or-UUID Media Auto-upload, Aspect Ratios and Durations per Model, higgsfield generate cost, draw_to_video Workflow, reframe Workflow, Gemini Omni Flash (gemini_omni), GPT Image 2 (gpt_image_2) (+38 more)

### Community 1 - "App Cover Composition"
Cohesion: 0.05
Nodes (29): compose_cover.py script, compose_cover.main(), AiStylistTemplate (ai-stylist.tsx), AppDetailTemplate (app-detail.tsx), PresetTemplate (preset.tsx), ShotsTemplate (shots.tsx), SkinEnhancerTemplate (skin-enhancer.tsx), StudioTemplate (studio.tsx) (+21 more)

### Community 10 - "Auth Boundary"
Cohesion: 0.24
Nodes (10): /api/user Browser-Safe Proxy Route, fetchCurrentUser(), requireCurrentUser() Server Auth Guard, SignInRequired Quanta Component, Auth Anti-Patterns, /__auth/login?return= Login Navigation, /__auth/logout?return= Logout Navigation, GET https://fnf.internal/user (server-only profile) (+2 more)

### Community 11 - "Image-to-Code Fidelity"
Cohesion: 0.18
Nodes (7): gpt_image_2 model, Design drift failure mode, One horizontal design board per section, Website phased pipeline (intake to deploy), Bespoke AI asset generation pipeline, Image-to-Code (Phase 3), Reference Boards (Phase 1)

### Community 13 - "FNF React Hooks"
Cohesion: 0.22
Nodes (9): FnfProvider, Provider Hooks (useFnf, useFnfJobClient, useFnfLlmClient, ...), Query Option Factories (jobsFeedQueryOptions, costQueryOptions, ...), useFnfWirePreview / getWirePreview, useSwitchWorkspaceMutation, createLlmClient (LLM chat/text, app-only), createRealtimeClient (Realtime Image Editing & Custom Styles), window.hf.requestGeneration Browser Approval (+1 more)

### Community 14 - "Soul ID Training"
Cohesion: 0.27
Nodes (10): Higgsfield Soul 2.0 (text2image_soul_v2), Training Failed Error, Higgsfield CLI Bootstrap (install + auth login), Basic+ Paid Plan Requirement, Soul Character (identity model, reference_id), higgsfield soul-id create/wait/list, Soul Variants (--soul-2 / --soul-cinematic), Soul Photo Guide (+2 more)

### Community 15 - "Website Build Flow"
Cohesion: 0.20
Nodes (9): No Higgsfield branding on website builds check (9c), app/app.manifest.json infra declaration, Supercomputer Design mode inspector, Higgsfield CLI (higgsfield website ...), React 19 + TanStack Start SSR Cloudflare Worker, --type website (standalone, no Higgsfield integration), Review Rubric (Phase 5), Website Flow reference (+1 more)

### Community 16 - "FNF SDK Backend Contract"
Cohesion: 0.25
Nodes (7): /api/user proxy route (preserve status + body), jobs.safeSubmit error-code branching, SDK clients (createJobClient / createMediaClient / createProfileClient), Submission confirmation gate (confirmation_rejected), createWorkflowPlatformAdapter (@higgsfield/fnf/workflow-platform), fnf SDK (@higgsfield/fnf), Higgsfield auth contract (/api/user, /__auth/login, /__auth/logout)

### Community 17 - "Threat Model"
Cohesion: 0.22
Nodes (9): validateUrl() Allowlist, Asset Classification, Attacker Model, Entry Point Inventory, IDOR via Predictable Resource IDs, Privilege Escalation via Client State, SSRF via Server Function, Test Data Contamination (Live D1) (+1 more)

### Community 18 - "Cover Animation"
Cohesion: 0.29
Nodes (6): End-frame reveal trick (--end-image), ~5s reveal beats (scene alive, text entrance, settle), seedance_2_0 video model, A4 seam-locked scroll scrub check (9e), A4 Seam-locked scroll scrub, Cover Animator reference (og_video_url)

### Community 19 - "Design Brief & Tiers"
Cohesion: 0.33
Nodes (4): Combinatorial pick (theme, background, type, hero, section system, components, spine, second-read), Narrative / concept spine, Delivery tier (editorial / cinema / spectacle), Phase 0 design brief (app/design-brief.md)

### Community 20 - "Motion & SSR Safety"
Cohesion: 0.29
Nodes (5): ClientOnly component, Screenshot-safe reveals check (9b), Phase 4 motion pass (Lenis + GSAP ScrollTrigger bridge), Pin-spacer trap, SSR tags [S] / [C] / [W]

### Community 21 - "Wow Maker Toolkit"
Cohesion: 0.33
Nodes (5): Component & block registries (shadcn, Magic UI, Cult UI, Tailark, ...), Framework toolkit (motion, gsap, lenis, three/R3F, ...), Scroll-scrub film effect, Signature effect patterns (§2), Wow Maker (ingredient directory)

### Community 22 - "Channel Banner Art"
Cohesion: 0.40
Nodes (5): Hand-Drawn Stick Figure Sketch Style, Night / Sleep Theme (moon, stars, ZZZ, sleepless figure in bed), Reflection / Writing / Reading Theme (scroll writing, open book, candlelight contemplation), Time Passing Motif (hourglass, wall clock at 4 o'clock), Channel Banner Illustration

### Community 24 - "Generation Feed Rendering"
Cohesion: 0.50
Nodes (5): prependGenerations / applyGenerations / flattenFeedPages, SDK Selectors (getPreviewUrl, getRawUrl, getMediaType, getJobPhase, hasResult, isTerminalJobStatus), HiggsfieldGenerationCard, Generation Feed and Preview Rendering, Generation Result Rendering Contract

### Community 25 - "Generation Job Clients"
Cohesion: 0.40
Nodes (4): useGenerationRun, createJobClient, createWorkflowPlatformAdapter (fnf.internal), generate createServerFn (POST)

### Community 26 - "Profile Picture Art"
Cohesion: 0.67
Nodes (4): Hand-Drawn Doodle Art Style, Meditating Stick Figure Character, Moon and Star Thought Bubble (Sleep/Night Motif), Profile Picture (Meditating Stick Figure Avatar)

### Community 27 - "Character References"
Cohesion: 0.67
Nodes (3): createCharacterClient, createReferenceClient (Elements), Elements and Custom-Reference Character Training

### Community 3 - "Worker Security Hardening"
Cohesion: 0.06
Nodes (28): applySecurityHeaders() (security-headers.server.ts), safeCompare() Timing-Safe Comparison, app/src/app-meta.json Page Metadata, FAQ Component + FAQPage Schema, robots.txt Server Route, sitemap.xml Server Route, StructuredData Component, Trailing Slash Normalization (+20 more)

### Community 5 - "Durable Object Containers"
Cohesion: 0.12
Nodes (16): AppContainer (Durable Object Container), AppContainer.bootAndStart(), container/server.mjs (per-job Map, /start, /status), AppContainer.stopIfIdle(), AppContainer.tick() Monitor, Container Token (container to website hop), Long Jobs Pattern (kickoff fast, persist+poll, keep-alive, deadline), Container Manifest Opt-In (+8 more)

### Community 6 - "FNF SDK & Media Clients"
Cohesion: 0.17
Nodes (10): downloadAuthenticatedFile() Blob Download Helper, useAttachments, POST /api/media/upload Route, createMediaClient, createProfileClient, fnf.internal Method Contract, Mandatory Generation Website Checklist, Model Catalog Snapshot (+2 more)

### Community 7 - "Design Recipe Rules"
Cohesion: 0.19
Nodes (6): CTA garment catalog (rationed trio), Anti-convergence ledger honored check (9d), CTA integrity + bespoke chrome check (9), Head kit complete check (5b), §A Mechanical gate (pre-deploy grep checklist), Design Recipe (craft floor)

### Community 8 - "Wow Effect Catalog"
Cohesion: 0.15
Nodes (13): A1 Single-shot hero scrub, A2 Long-form chaptered scrub, A3 Product turntable, B1 Cutout parallax rig, B2 Grade-shift interaction pair, B3 3D subject scene, C1 Displacement/liquid hover, C2 Particle dissolve (+5 more)

### Community 9 - "Marketing Studio Ads"
Cohesion: 0.28
Nodes (12): Ad Reference Polling Loop (queued -> completed), Ad Formats (mandatory --format-id), Click-to-Ad Shortcut, higgsfield generate create --wait, Marketing Studio, Marketing Studio Ad References, Marketing Avatars (preset vs custom), Marketing Studio Brand Kits (+4 more)

## Ambiguous Edges - Review These
- `Forbidden Animation Patterns (no window scroll listener)` → `ScrollScrub`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/scroll-scrub-asset-react.md · relation: conceptually_related_to
- `Dark Mode Protocol (dual-mode by default)` → `Higgsfield Integration Rules (no restyle, no header, always dark)`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md · relation: conceptually_related_to
- `Image and Visual Asset Strategy (gen-tool first)` → `Asset Coherence Check`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/design-taste-frontend.md · relation: conceptually_related_to
- `AppContainer (Durable Object Container)` → `Durable Objects Export Rule`  [AMBIGUOUS]
  .agents/skills/higgsfield-websites/references/runtime-and-infra.md · relation: conceptually_related_to

## Knowledge Gaps
- **107 isolated node(s):** `HorizontalPan`, `AI Tells (Forbidden Patterns)`, `RevealStagger`, `Apple Liquid Glass Honest Web Approximation`, `Layout Discipline Hard Rules (hero fit, eyebrow restraint, zigzag cap)` (+102 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 165 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `higgsfield-websites Skill (router)` connect `Website Build Flow` to `App Cover Composition`, `Design Recipe Rules`, `Wow Effect Catalog`, `Image-to-Code Fidelity`, `Cover Animation`, `Wow Maker Toolkit`?**
  _High betweenness centrality (0.047) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `ScrollScrub` (e.g. with `No useState for Continuous Input Values` and `StickyStack`) actually correct?**
  _`ScrollScrub` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `HorizontalPan`, `AI Tells (Forbidden Patterns)`, `RevealStagger` to the rest of the system?**
  _107 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Scroll-Scrub React Layout` be split into smaller, more focused modules?**
  _Cohesion score 0.06543385490753911 - nodes in this community are weakly interconnected._
- **Why does `Wow Catalog (Tier-1 techniques)` connect `Wow Effect Catalog` to `Cover Animation`, `Design Brief & Tiers`, `Website Build Flow`, `Design Recipe Rules`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Forbidden Animation Patterns (no window scroll listener)` and `ScrollScrub`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Dark Mode Protocol (dual-mode by default)` and `Higgsfield Integration Rules (no restyle, no header, always dark)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._