import { PhoneNotification } from "@/components/home/phone-frame";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

export function LockScreen({ notified }: { notified: boolean }) {
	return (
		<div className="flex h-full flex-col items-center px-3 pt-16">
			<div className="text-sm font-medium text-gray">
				{m.marketing_demo_day()}
			</div>
			<div className="text-6xl font-semibold tracking-[-0.03em] text-ink tabular-nums">
				{notified ? "09:00" : "08:59"}
			</div>
			<PhoneNotification
				title={m.marketing_demo_reminder_title()}
				body={m.marketing_demo_reminder_body()}
				className={cn(
					"mt-8 w-full transition-all duration-500",
					notified ? "translate-y-0 opacity-100" : "-translate-y-3 opacity-0",
				)}
			/>
		</div>
	);
}

const inboxRows = [
	{
		title: m.marketing_demo_reminder_title,
		body: m.marketing_demo_reminder_body,
		time: "09:00",
		unread: true,
	},
	{
		title: m.marketing_demo_recovered_title,
		body: m.marketing_demo_recovered_body,
		time: "03:04",
		unread: false,
	},
	{
		title: m.marketing_demo_down_title,
		body: m.marketing_demo_down_body,
		time: "03:00",
		unread: false,
	},
	{
		title: m.marketing_demo_ssl_title,
		body: m.marketing_demo_ssl_body,
		time: "00:10",
		unread: false,
	},
] as const;

export function InboxScreen() {
	return (
		<div className="h-full px-3 pt-12 text-left">
			<div className="px-1 text-2xl font-semibold tracking-[-0.02em] text-ink">
				{m.marketing_demo_inbox_title()}
			</div>
			<div className="px-1 text-xs text-gray">
				{m.marketing_demo_inbox_unread()}
			</div>

			<div className="mt-3 flex gap-1.5 text-[11px] font-medium whitespace-nowrap">
				<span className="rounded-full bg-solid px-2.5 py-1 text-solid-ink">
					{m.marketing_demo_filter_all()}
				</span>
				<span className="rounded-full bg-wash px-2.5 py-1 text-gray">
					{m.marketing_demo_filter_unread()}
				</span>
				<span className="rounded-full bg-wash px-2.5 py-1 text-gray">
					site-uptime
				</span>
			</div>

			<div className="mt-4 px-1 text-xs font-semibold text-gray">
				{m.marketing_demo_today()}
			</div>
			<div className="mt-1.5 divide-y divide-line rounded-2xl border border-line bg-surface">
				{inboxRows.map(({ title, body, time, unread }) => (
					<div key={time} className="flex gap-2 px-3 py-2.5">
						<span
							className={cn(
								"mt-1.5 size-1.5 shrink-0 rounded-full",
								unread && "bg-ink",
							)}
						/>
						<div className="min-w-0 flex-1">
							<div className="flex items-baseline justify-between gap-2">
								<span
									className={cn(
										"truncate text-[13px]",
										unread ? "font-medium text-ink" : "text-gray",
									)}
								>
									{title()}
								</span>
								<span className="shrink-0 text-[11px] text-gray tabular-nums">
									{time}
								</span>
							</div>
							<div className="truncate text-xs text-gray">{body()}</div>
						</div>
					</div>
				))}
			</div>
		</div>
	);
}
