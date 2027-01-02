import { createFileRoute, Link, redirect } from "@tanstack/react-router";
import { Building2, Check, UserRound } from "lucide-react";
import { AuthCard, AuthLayout, AuthPending } from "@/components/layout";
import { buttonVariants } from "@/components/ui/button";
import type { AccountSummary } from "@/lib/auth/account";
import { requireSession } from "@/lib/auth/guards";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

export const Route = createFileRoute("/accounts")({
	ssr: false,
	pendingComponent: AuthPending,
	beforeLoad: async ({ context, location }) => {
		const me = await requireSession({ context, location });
		if (me.accounts.length === 0) {
			throw redirect({ to: "/sign" });
		}
		if (me.accounts.length === 1) {
			throw redirect({
				to: "/$account_slug",
				params: { account_slug: me.accounts[0].slug },
			});
		}
		return { me };
	},
	component: AccountsPage,
});

function AccountsPage() {
	const { me } = Route.useRouteContext();
	const lastSlug = me.last_account_slug;
	const description = lastSlug
		? m.account_pick_account_last_used({ slug: lastSlug })
		: m.account_pick_account();

	return (
		<AuthLayout>
			<AuthCard description={description}>
				<ul className="flex flex-col gap-2">
					{me.accounts.map((account) => (
						<AccountChoice
							key={account.id}
							account={account}
							lastUsed={account.slug === lastSlug}
						/>
					))}
				</ul>
			</AuthCard>
		</AuthLayout>
	);
}

function AccountChoice({
	account,
	lastUsed,
}: {
	account: AccountSummary;
	lastUsed: boolean;
}) {
	const Icon = account.personal ? UserRound : Building2;

	return (
		<li>
			<Link
				to="/$account_slug"
				params={{ account_slug: account.slug }}
				className={cn(
					buttonVariants({ variant: "outline" }),
					"h-auto w-full justify-start gap-3 px-3 py-3",
					lastUsed && "border-primary/40 bg-primary/5",
				)}
			>
				<span className="flex size-8 shrink-0 items-center justify-center rounded-lg border border-line bg-wash">
					<Icon className="size-4 text-ink" />
				</span>
				<span className="flex min-w-0 flex-1 flex-col items-start text-left">
					<span className="truncate font-medium text-ink">{account.name}</span>
					<span className="truncate type-meta text-xs text-gray">
						{account.personal
							? m.account_type_personal()
							: m.account_type_team()}{" "}
						· /{account.slug}
						{lastUsed ? m.auth_last_used_suffix() : ""}
					</span>
				</span>
				{lastUsed ? <Check className="size-4 shrink-0 text-ink" /> : null}
			</Link>
		</li>
	);
}
