import { Checkbox as CheckboxPrimitive } from "@base-ui/react/checkbox";
import { CheckIcon } from "lucide-react";
import { cn } from "@/lib/utils";

function Checkbox({ className, ...props }: CheckboxPrimitive.Root.Props) {
	return (
		<CheckboxPrimitive.Root
			data-slot="checkbox"
			className={cn(
				"peer relative flex size-4.5 shrink-0 items-center justify-center rounded border border-line-strong bg-surface transition-all outline-none cursor-pointer focus-visible:border-ink focus-visible:shadow-[0_0_0_3px_color-mix(in_srgb,var(--ink)_10%,transparent)] disabled:cursor-not-allowed disabled:opacity-40 data-checked:border-solid data-checked:bg-solid data-checked:text-solid-ink",
				className,
			)}
			{...props}
		>
			<CheckboxPrimitive.Indicator
				data-slot="checkbox-indicator"
				className="grid place-content-center text-current transition-none [&>svg]:size-3.5"
			>
				<CheckIcon />
			</CheckboxPrimitive.Indicator>
		</CheckboxPrimitive.Root>
	);
}

export { Checkbox };
