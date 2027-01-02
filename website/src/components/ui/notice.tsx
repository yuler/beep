import type * as React from "react";

import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

export type NoticeTone = "default" | "success" | "warning" | "danger";

export interface NoticeProps extends React.ComponentProps<"div"> {
	label?: string;
	error?: boolean;
	tone?: NoticeTone;
}

const NOTICE_SURFACE: Record<NoticeTone, string> = {
	default: "border-line bg-wash",
	success:
		"border-[color-mix(in_srgb,var(--success)_25%,transparent)] bg-success-soft",
	warning:
		"border-[color-mix(in_srgb,var(--warning)_25%,transparent)] bg-warning-soft",
	danger:
		"border-[color-mix(in_srgb,var(--danger)_25%,transparent)] bg-danger-soft",
};

const NOTICE_DOT: Record<NoticeTone, string> = {
	default: "bg-gray-subtle",
	success: "bg-success",
	warning: "bg-warning",
	danger: "bg-danger",
};

const NOTICE_LABEL: Record<NoticeTone, string> = {
	default: "text-gray",
	success: "text-success",
	warning: "text-warning",
	danger: "text-danger",
};

export function Notice({
	className,
	label,
	error,
	tone,
	children,
	...props
}: NoticeProps) {
	const resolvedTone: NoticeTone = tone ?? (error ? "danger" : "default");
	const resolvedLabel = label ?? (error ? m.common_error() : undefined);
	return (
		<div
			className={cn(
				"flex items-start gap-2.5 rounded-lg border px-3 py-2.5 text-sm text-ink",
				NOTICE_SURFACE[resolvedTone],
				className,
			)}
			{...props}
		>
			<span
				aria-hidden="true"
				className={cn(
					"mt-1.5 inline-block size-1.5 shrink-0 rounded-full",
					NOTICE_DOT[resolvedTone],
				)}
			/>
			{resolvedLabel && (
				<span
					className={cn(
						"type-kicker shrink-0 select-none pt-0.5",
						NOTICE_LABEL[resolvedTone],
					)}
				>
					{resolvedLabel}
				</span>
			)}
			<div className="flex-1 min-w-0">{children}</div>
		</div>
	);
}
