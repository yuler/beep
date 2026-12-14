import { LocaleSwitcher } from "@/components/layout/locale-switcher";
import { ThemeToggle } from "@/components/theme-toggle";
import { localizeHref, m } from "@/lib/locale";

export function SiteFooter() {
	return (
		<footer className="border-t border-line bg-ground">
			<div className="mx-auto flex max-w-[1080px] flex-col gap-2 px-4 py-8 type-meta text-gray sm:flex-row sm:items-center sm:justify-between md:px-6 lg:px-8">
				<p>{m.marketing_footer_tagline()}</p>
				<nav className="flex flex-wrap items-center gap-5 text-sm text-gray">
					<a href={localizeHref("/#features")}>
						{m.marketing_features_title()}
					</a>
					<a href={localizeHref("/#faq")}>FAQ</a>
					<a href="https://github.com/yuler/beep/tree/main/docs">
						{m.marketing_docs()}
					</a>
					<a href="https://github.com/yuler/beep">GitHub</a>
					<div className="flex">
						<LocaleSwitcher />
						<ThemeToggle />
					</div>
				</nav>
			</div>
		</footer>
	);
}
