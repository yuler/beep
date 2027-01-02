import { Link, useRouterState } from "@tanstack/react-router";
import { type ReactNode, useEffect, useState } from "react";
import { AccountSwitcher } from "@/components/dashboard/account-switcher";
import { SidebarUserMenu } from "@/components/dashboard/sidebar-user-menu";
import { LocaleSwitcher } from "@/components/layout/locale-switcher";
import { LogoMark } from "@/components/logo-mark";
import { ThemeToggle } from "@/components/theme-toggle";
import { TooltipProvider } from "@/components/ui/tooltip";
import type { MeResponse } from "@/lib/api/session";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

export function DashboardShell({
	user,
	accounts,
	slug,
	children,
}: {
	user: MeResponse["identity"] | null;
	accounts: MeResponse["accounts"];
	slug: string;
	children: ReactNode;
}) {
	const pathname = useRouterState({ select: (s) => s.location.pathname });
	const [activeSlug, setActiveSlug] = useState(slug);

	useEffect(() => {
		setActiveSlug(slug);
	}, [slug]);

	const isAdmin = pathname === "/admin" || pathname.startsWith("/admin/");
	const isMy = pathname === "/my" || pathname.startsWith("/my/");
	const isDev = pathname === "/dev" || pathname.startsWith("/dev/");

	const tabBaseClass =
		"relative py-2.5 px-2.5 text-[13px] inline-flex items-center whitespace-nowrap transition-colors";
	const tabInactiveClass = "text-gray font-normal hover:text-ink";
	const tabActiveClass =
		"text-ink font-medium after:absolute after:inset-x-2.5 after:bottom-0 after:h-[2px] after:rounded-t-xs after:bg-ink";

	return (
		<TooltipProvider>
			<div className="flex min-h-svh flex-col bg-ground text-ink">
				{/* Top AppBar */}
				<header className="sticky top-0 z-50 h-13 md:h-14 border-b border-line bg-surface">
					<div className="mx-auto flex h-full max-w-[1080px] items-center justify-between px-4 md:px-6 lg:px-8">
						{/* Left: LogoMark + Beep name + Account Switcher */}
						<div className="flex items-center gap-2 sm:gap-2.5">
							<Link
								to="/"
								aria-label={m.term_beep()}
								className="inline-flex items-center gap-2 text-ink hover:opacity-80 transition-opacity"
							>
								<LogoMark className="size-5 text-ink" />
								<span className="text-sm font-semibold tracking-[-0.01em] hidden sm:inline">
									{m.term_beep()}
								</span>
							</Link>
							<span
								aria-hidden="true"
								className="text-gray-subtle font-light select-none"
							>
								/
							</span>
							<AccountSwitcher
								accounts={accounts}
								slug={activeSlug}
								onSelect={(account) => setActiveSlug(account.slug)}
							/>
						</div>

						{/* Right: LocaleSwitcher + ThemeToggle + UserMenu */}
						<div className="flex items-center gap-1.5">
							<LocaleSwitcher className="border-transparent bg-transparent shadow-none text-gray hover:text-ink hover:bg-hover size-8 sm:size-8 min-h-0 sm:min-h-0" />
							<ThemeToggle className="border-transparent bg-transparent shadow-none text-gray hover:text-ink hover:bg-hover size-8 sm:size-8 min-h-0 sm:min-h-0" />
							{user && <SidebarUserMenu user={user} currentSlug={activeSlug} />}
						</div>
					</div>
				</header>

				{/* Subnav row: sticky below AppBar */}
				<nav className="sticky top-13 md:top-14 z-40 bg-surface border-b border-line">
					<div className="mx-auto max-w-[1080px] px-4 md:px-6 lg:px-8">
						<div className="-mx-2.5 flex items-center gap-1 overflow-x-auto no-scrollbar">
							{isAdmin ? (
								<>
									<Link
										to="/$account_slug"
										params={{ account_slug: activeSlug }}
										className={cn(tabBaseClass, tabInactiveClass)}
									>
										← {m.nav_back_to_workspace()}
									</Link>
									<Link
										to="/admin/jobs"
										className={cn(
											tabBaseClass,
											pathname === "/admin/jobs"
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_jobs()}
									</Link>
									<Link
										to="/admin/stats"
										className={cn(
											tabBaseClass,
											pathname === "/admin/stats"
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_stats()}
									</Link>
								</>
							) : isMy ? (
								<>
									<Link
										to="/$account_slug"
										params={{ account_slug: activeSlug }}
										className={cn(tabBaseClass, tabInactiveClass)}
									>
										← {m.nav_back_to_workspace()}
									</Link>
									<Link
										to="/my/settings"
										className={cn(
											tabBaseClass,
											pathname === "/my/settings"
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.my_profile_settings()}
									</Link>
									<Link
										to="/my/access_tokens"
										className={cn(
											tabBaseClass,
											pathname === "/my/access_tokens"
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_api_tokens()}
									</Link>
								</>
							) : isDev ? (
								<>
									<Link
										to="/$account_slug"
										params={{ account_slug: activeSlug }}
										className={cn(tabBaseClass, tabInactiveClass)}
									>
										← {m.nav_back_to_workspace()}
									</Link>
									<Link
										to="/dev/letters"
										className={cn(
											tabBaseClass,
											pathname === "/dev/letters"
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_letters()}
									</Link>
								</>
							) : (
								<>
									<Link
										to="/$account_slug"
										params={{ account_slug: slug }}
										activeOptions={{ exact: true }}
										className={cn(
											tabBaseClass,
											pathname === `/${slug}` || pathname === `/${slug}/`
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_home()}
									</Link>
									<Link
										to="/$account_slug/beeps"
										params={{ account_slug: slug }}
										className={cn(
											tabBaseClass,
											pathname === `/${slug}/beeps` ||
												pathname.startsWith(`/${slug}/beeps/`)
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_beeps()}
									</Link>
									<Link
										to="/$account_slug/beepers"
										params={{ account_slug: slug }}
										className={cn(
											tabBaseClass,
											pathname === `/${slug}/beepers` ||
												pathname.startsWith(`/${slug}/beepers/`)
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_beepers()}
									</Link>
									<Link
										to="/$account_slug/runners"
										params={{ account_slug: slug }}
										className={cn(
											tabBaseClass,
											pathname === `/${slug}/runners` ||
												pathname.startsWith(`/${slug}/runners/`)
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_runners()}
									</Link>
									<Link
										to="/$account_slug/settings"
										params={{ account_slug: slug }}
										className={cn(
											tabBaseClass,
											pathname === `/${slug}/settings` ||
												pathname.startsWith(`/${slug}/settings/`)
												? tabActiveClass
												: tabInactiveClass,
										)}
									>
										{m.nav_settings()}
									</Link>
								</>
							)}
						</div>
					</div>
				</nav>

				{/* Main page content */}
				<main className="flex-1 w-full mx-auto max-w-[1080px] px-4 py-6 md:px-6 lg:px-8">
					{children}
				</main>
			</div>
		</TooltipProvider>
	);
}
