import type * as React from "react";

import { cn } from "@/lib/utils";

export interface SegmentedItem<T extends string = string> {
	value: T;
	label: React.ReactNode;
	disabled?: boolean;
}

export interface SegmentedProps<T extends string = string> {
	value: T;
	onChange: (value: T) => void;
	items: SegmentedItem<T>[];
	className?: string;
}

export function Segmented<T extends string = string>({
	value,
	onChange,
	items,
	className,
}: SegmentedProps<T>) {
	return (
		<div
			role="tablist"
			className={cn(
				"inline-flex items-center gap-0.5 rounded-[10px] border border-line bg-wash p-[3px] text-sm",
				className,
			)}
		>
			{items.map((item) => {
				const isSelected = item.value === value;
				return (
					<button
						key={item.value}
						type="button"
						role="tab"
						aria-selected={isSelected}
						disabled={item.disabled}
						onClick={() => onChange(item.value)}
						className={cn(
							"flex-1 min-h-[34px] rounded-[7px] px-3 py-1.5 text-center text-xs sm:text-sm font-medium whitespace-nowrap transition-all cursor-pointer select-none outline-none",
							isSelected
								? "bg-surface text-ink shadow-[0_1px_2px_rgba(0,0,0,0.08)]"
								: "bg-transparent text-gray hover:text-ink",
							item.disabled && "opacity-40 cursor-not-allowed",
						)}
					>
						{item.label}
					</button>
				);
			})}
		</div>
	);
}
