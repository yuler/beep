import { Link } from "@tanstack/react-router";
import { LocaleSwitcher } from "@/components/layout/locale-switcher";
import { SiteAuthButton } from "@/components/layout/site-auth-button";
import { LogoMark } from "@/components/logo-mark";
import { ThemeToggle } from "@/components/theme-toggle";
import { m } from "@/locale/paraglide/messages";

function SiteHeaderActions({ showAuth = true }: { showAuth?: boolean }) {
	return (
		<div className="flex items-center gap-1.5">
			<LocaleSwitcher className="size-8 sm:size-8 min-h-0 sm:min-h-0 border-line bg-surface shadow-none text-gray hover:text-ink" />
			<ThemeToggle className="size-8 sm:size-8 min-h-0 sm:min-h-0 border-line bg-surface shadow-none text-gray hover:text-ink" />
			{showAuth ? <SiteAuthButton variant="default" size="sm" /> : null}
		</div>
	);
}

export function SiteHeader({
	variant = "bar",
}: {
	variant?: "bar" | "actions";
}) {
	if (variant === "actions") {
		return (
			<div className="fixed top-0 inset-x-0 z-50 pointer-events-none">
				<div className="mx-auto flex h-13 md:h-14 max-w-[1080px] items-center justify-end px-4 md:px-6 lg:px-8">
					<div className="pointer-events-auto">
						<SiteHeaderActions showAuth={false} />
					</div>
				</div>
			</div>
		);
	}

	return (
		<header className="sticky top-0 z-50 h-13 md:h-14 border-b border-line bg-surface">
			<div className="mx-auto flex h-full max-w-[1080px] items-center justify-between px-4 md:px-6 lg:px-8">
				<Link
					to="/"
					aria-label={m.term_beep()}
					className="inline-flex items-center gap-2 text-ink hover:opacity-80 transition-opacity"
				>
					<LogoMark className="size-5 text-ink" />
					<span className="text-sm font-semibold tracking-[-0.01em]">
						{m.term_beep()}
					</span>
				</Link>
				<SiteHeaderActions />
			</div>
		</header>
	);
}
