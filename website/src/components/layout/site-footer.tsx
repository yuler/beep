import { Link } from "@tanstack/react-router";
import { LogoMark } from "@/components/logo-mark";
import { GITHUB_URL } from "@/config";
import { buildInfo } from "@/lib/build-info";
import { m } from "@/locale/paraglide/messages";

const linkClass =
	"inline-flex min-h-11 items-center text-sm text-gray hover:text-ink md:min-h-8";

export function SiteFooter() {
	return (
		<footer className="border-t border-line bg-ground pb-[env(safe-area-inset-bottom)]">
			<div className="mx-auto grid max-w-[1080px] gap-8 px-4 py-10 md:grid-cols-2 md:px-6 md:py-12 lg:px-8">
				<div>
					<Link to="/" className="inline-flex items-center gap-2 text-ink">
						<LogoMark className="size-5" />
						<span className="text-sm font-semibold">{m.term_beep()}</span>
					</Link>
					<p className="mt-3 text-sm text-gray">
						{m.marketing_footer_tagline()}
					</p>
					<p className="mt-1 text-[13px] text-gray">
						© 2026–2027 Yuler · {buildInfo.version}
					</p>
				</div>

				<div className="grid grid-cols-2 gap-6">
					<nav aria-labelledby="footer-product">
						<h2 id="footer-product" className="mb-1 text-sm text-ink">
							{m.marketing_footer_product()}
						</h2>
						<ul>
							<li>
								<Link to="/" hash="features" className={linkClass}>
									{m.marketing_footer_features()}
								</Link>
							</li>
							<li>
								<Link to="/" hash="download" className={linkClass}>
									{m.marketing_footer_download()}
								</Link>
							</li>
							<li>
								<a href={`${GITHUB_URL}/releases`} className={linkClass}>
									{m.marketing_footer_changelog()}
								</a>
							</li>
							<li>
								<a href={GITHUB_URL} className={linkClass}>
									GitHub
								</a>
							</li>
						</ul>
					</nav>
					<nav aria-labelledby="footer-help">
						<h2 id="footer-help" className="mb-1 text-sm text-ink">
							{m.marketing_footer_help()}
						</h2>
						<ul>
							<li>
								<Link to="/support" className={linkClass}>
									{m.marketing_footer_support()}
								</Link>
							</li>
							<li>
								<Link to="/privacy" className={linkClass}>
									{m.marketing_footer_privacy()}
								</Link>
							</li>
							<li>
								<Link to="/terms" className={linkClass}>
									{m.marketing_footer_terms()}
								</Link>
							</li>
						</ul>
					</nav>
				</div>
			</div>
		</footer>
	);
}
