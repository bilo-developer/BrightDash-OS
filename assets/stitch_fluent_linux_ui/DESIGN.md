---
name: Hybrid OS Design System
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1b1b1c'
  surface-container: '#202020'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353535'
  on-surface: '#e5e2e1'
  on-surface-variant: '#c0c7d4'
  inverse-surface: '#e5e2e1'
  inverse-on-surface: '#303030'
  outline: '#8a919e'
  outline-variant: '#404752'
  surface-tint: '#a3c9ff'
  primary: '#a3c9ff'
  on-primary: '#00315c'
  primary-container: '#0078d4'
  on-primary-container: '#ffffff'
  inverse-primary: '#0060ab'
  secondary: '#ffb59e'
  on-secondary: '#5e1700'
  secondary-container: '#c33900'
  on-secondary-container: '#ffe7e0'
  tertiary: '#ffb689'
  on-tertiary: '#512300'
  tertiary-container: '#bc5b00'
  on-tertiary-container: '#ffffff'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#d3e3ff'
  primary-fixed-dim: '#a3c9ff'
  on-primary-fixed: '#001c39'
  on-primary-fixed-variant: '#004883'
  secondary-fixed: '#ffdbd0'
  secondary-fixed-dim: '#ffb59e'
  on-secondary-fixed: '#3a0b00'
  on-secondary-fixed-variant: '#852400'
  tertiary-fixed: '#ffdbc8'
  tertiary-fixed-dim: '#ffb689'
  on-tertiary-fixed: '#311300'
  on-tertiary-fixed-variant: '#743500'
  background: '#131313'
  on-background: '#e5e2e1'
  surface-variant: '#353535'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 48px
    fontWeight: '700'
    lineHeight: 56px
    letterSpacing: -0.02em
  display-lg-mobile:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  title-lg:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '500'
    lineHeight: 28px
  body-base:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-sm:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  label-mono:
    fontFamily: Geist
    fontSize: 13px
    fontWeight: '500'
    lineHeight: 16px
    letterSpacing: 0.02em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  unit: 4px
  gutter: 16px
  margin-mobile: 16px
  margin-desktop: 24px
  taskbar-height: 48px
  window-padding: 24px
---

## Brand & Style

This design system establishes a high-performance, hybrid aesthetic that bridges the familiarity of modern productivity OSs with the customizable, translucent nature of open-source desktop environments. The personality is **functional, technical, and atmospheric**. It targets power users, developers, and creative professionals who value a polished interface that feels "lighter" than traditional enterprise software.

The visual style is a specialized blend of **Glassmorphism** and **Corporate Modern**. It utilizes a layered surface approach where windows feel like physical glass sheets floating over a workspace. The emotional goal is to evoke a sense of focused calm—eliminating visual clutter while providing clear, tactile feedback for every interaction.

## Colors

The palette is anchored by a deep **Charcoal Dark Mode**, designed to reduce eye strain during long sessions. 

- **Primary (Blue):** Used for system-critical actions, primary buttons, and the default "Windows-inspired" accent.
- **Secondary (Orange):** Used for creative tools, community-driven features, or as an alternative brand accent reminiscent of Linux distributions.
- **Surface:** The background isn't solid; it is a 75% opaque charcoal that allows desktop wallpapers to bleed through with a heavy blur effect.
- **Neutral Scales:** Grays are slightly blue-tinted to maintain a cool, technical temperature throughout the UI.

## Typography

The system utilizes **Inter** for all primary UI elements to ensure maximum legibility across high-density displays. It provides a neutral, modern skeleton that doesn't distract from the translucent UI.

For technical details, file paths, and metadata, **Geist** is used to provide a monospaced, developer-friendly touch that reinforces the system's hybrid nature.

- **Headlines:** Keep tracking tight (-0.02em) for a more "app-like" feel.
- **Body:** Standard 16px for comfortable reading, scaling down to 14px for sidebar lists and secondary information.
- **Mono:** Reserved for system stats, code snippets, and terminal-style inputs.

## Layout & Spacing

This design system follows a **Fixed-Fluid Hybrid** model. The core interaction hub is a **Centered Taskbar** that adapts its width based on the number of pinned and active applications.

- **The Grid:** A 12-column layout is used for internal application views. Windows have a default minimum width of 320px.
- **Whitespace:** Emphasize "Airy" layouts. Content within windows should never touch the edge; a consistent 24px internal padding (window-padding) is required for all primary containers.
- **Safe Zones:** Ensure a 48px exclusion zone at the bottom of the screen to account for the persistent Taskbar.
- **Responsive:** On mobile/tablet factors, the taskbar transforms into a pill-shaped dock with increased touch targets.

## Elevation & Depth

Depth is conveyed through **Tonal Layering** and **Backdrop Blurs** rather than heavy shadows.

1.  **Level 0 (Desktop):** The base wallpaper.
2.  **Level 1 (The Taskbar):** High-blur (30px), 60% opacity surface. No border, only a 1px top highlight.
3.  **Level 2 (Inactive Windows):** Lower blur (10px), 80% opacity. Subtle 0.5px neutral outline.
4.  **Level 3 (Active Windows):** The "Mica" effect. 90% opacity with a distinct 1px border using a "Linear Gradient" (top-left to bottom-right) of white at 10% to white at 0% to create a glass edge.
5.  **Level 4 (Modals/Popovers):** Standard high-diffusion ambient shadow (Black, 20% alpha, 16px blur) to pull the element significantly forward.

## Shapes

The shape language is consistently soft but professional. 

- **Windows & Large Cards:** Use `rounded-lg` (16px) to give the OS a friendly, approachable silhouette.
- **Buttons & Inputs:** Use the base `roundedness` (8px) for a crisp, functional look.
- **Icons & Status Dots:** Use full pill-shaping (circular) for status indicators and active app pips on the taskbar.

Avoid sharp 0px corners entirely, as they conflict with the organic glass-morphism aesthetic.

## Components

### Buttons
- **Primary:** Solid `#0078D4` or `#E95420` with white text. Subtle 1px inner highlight on the top edge.
- **Secondary:** Semi-transparent white (10%) with a 1px solid border.
- **Ghost:** No background, primary color text. Used for low-emphasis window controls.

### Taskbar & Start Menu
- **Taskbar:** A centered floating pill. Active apps are marked by a small 4px horizontal line underneath the icon.
- **Start Menu:** A large `rounded-xl` container with a search bar at the top and a grid of icons. The background must use a 40px backdrop-filter blur.

### Input Fields
- **Search/Text:** 8px rounded, 1px dark border. On focus, the border glows with the primary accent color and a 2px outer halo.

### Cards & Windows
- **Title Bars:** Integrated into the window content (no separate header color). Navigation controls (Close, Min, Max) are placed in the top right with 12px circular hit areas.
- **Lists:** Hover states on list items should use a subtle 5% white overlay with 4px rounded corners.

### Chips & Badges
- Used for system tags (e.g., "CPU High", "Connected"). They should be semi-transparent versions of their status color (e.g., Error is `#E74C3C` at 15% opacity with solid text).