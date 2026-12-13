import { Input as InputPrimitive } from "@base-ui/react/input";
import type * as React from "react";

import { cn } from "@/lib/utils";

function Input({ className, type, ...props }: React.ComponentProps<"input">) {
	return (
		<InputPrimitive
			type={type}
			data-slot="input"
			className={cn(
				"w-full min-w-0 rounded-lg border border-line-strong bg-surface px-3 py-2 text-base text-ink placeholder:text-gray-subtle transition-all outline-none disabled:pointer-events-none disabled:cursor-not-allowed disabled:opacity-40 sm:text-sm focus-visible:border-ink focus-visible:shadow-[0_0_0_3px_color-mix(in_srgb,var(--ink)_10%,transparent)] aria-[invalid=true]:border-danger aria-[invalid=true]:focus-visible:border-danger aria-[invalid=true]:focus-visible:shadow-[0_0_0_3px_color-mix(in_srgb,var(--danger)_16%,transparent)]",
				className,
			)}
			{...props}
		/>
	);
}

function TextField({
	className,
	type,
	...props
}: React.ComponentProps<"input">) {
	return <Input className={className} type={type} {...props} />;
}

export { Input, TextField };
