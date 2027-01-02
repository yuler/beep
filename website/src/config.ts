// Base URL of the Rails core API / auth server.
// Inlined from process.env.VITE_* (mise / Docker). Empty → Mode B same-origin /api.
export const CORE_URL = import.meta.env.VITE_CORE_URL;

// GitHub repo (owner/name) serving the CLI install script + releases.
// Inlined from VITE_GITHUB_REPO (mise / Docker); override for forks/renames.
export const GITHUB_REPO = import.meta.env.VITE_GITHUB_REPO || "yuler/beep";

export const GITHUB_URL = `https://github.com/${GITHUB_REPO}`;

// Swap for the App Store URL once approved, and regenerate public/testflight-qr.svg.
export const IOS_APP_URL = "https://testflight.apple.com/join/cNyqDeCP";

export const SUPPORT_EMAIL = "is.yuler@gmail.com";

/** Demo MP4 and its poster under public/. The homepage video button stays hidden while null. */
export const DEMO_VIDEO: { src: string; poster: string } | null = null;

/** Origin that external clients (cron, curl) should call. Mode A: core host; Mode B: this site. */
export function publicApiOrigin(): string {
	if (CORE_URL) return CORE_URL.replace(/\/$/, "");
	if (typeof window !== "undefined") return window.location.origin;
	return "";
}

/** Absolute URL to a Rails HTML page. Empty in Mode B — core is not public. */
export function coreAppUrl(path: string): string {
	if (!CORE_URL) return "";
	const normalized = path.startsWith("/") ? path : `/${path}`;
	return `${CORE_URL}${normalized}`;
}
