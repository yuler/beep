import type { ReactNode } from "react";
import { LogoMark } from "@/components/logo-mark";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

export function PhoneFrame({
	children,
	className,
}: {
	children: ReactNode;
	className?: string;
}) {
	return (
		<div
			className={cn(
				"relative h-[540px] w-[264px] shrink-0 overflow-hidden rounded-[44px] border border-line-strong bg-wash p-2 shadow-card",
				className,
			)}
		>
			<div className="relative h-full overflow-hidden rounded-[36px] border border-line bg-ground">
				<div className="absolute top-2.5 left-1/2 z-10 h-5 w-18 -translate-x-1/2 rounded-full bg-black" />
				{children}
			</div>
		</div>
	);
}

export function PhoneNotification({
	title,
	body,
	className,
}: {
	title: string;
	body: string;
	className?: string;
}) {
	return (
		<div
			className={cn(
				"flex items-center gap-2.5 rounded-2xl border border-line bg-surface p-3 text-left shadow-card",
				className,
			)}
		>
			<span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-solid text-solid-ink">
				<LogoMark className="size-4.5" />
			</span>
			<span className="min-w-0 flex-1">
				<span className="flex items-baseline justify-between gap-2">
					<span className="truncate text-[13px] font-semibold text-ink">
						{title}
					</span>
					<span className="shrink-0 text-[11px] text-gray">
						{m.marketing_demo_now()}
					</span>
				</span>
				<span className="mt-0.5 block truncate text-xs text-gray">{body}</span>
			</span>
		</div>
	);
}
