import * as React from "react";
import {
	Dialog,
	DialogClose,
	DialogContent,
	DialogDescription,
	DialogFooter,
	DialogHeader,
	DialogTitle,
	DialogTrigger,
} from "@/components/ui/dialog";
import {
	Drawer,
	DrawerClose,
	DrawerContent,
	DrawerDescription,
	DrawerFooter,
	DrawerHeader,
	DrawerTitle,
	DrawerTrigger,
} from "@/components/ui/drawer";
import { useIsMobile } from "@/hooks/use-mobile";
import { cn } from "@/lib/utils";

function resolveClassName(className: unknown): string | undefined {
	return typeof className === "string" ? className : undefined;
}

function resolveStyle(style: unknown): React.CSSProperties | undefined {
	return style && typeof style !== "function"
		? (style as React.CSSProperties)
		: undefined;
}

const ResponsiveDialogContext = React.createContext<boolean | null>(null);

function useResponsiveDialogIsMobile() {
	const isMobile = React.useContext(ResponsiveDialogContext);
	if (isMobile === null) {
		throw new Error(
			"ResponsiveDialog components must be used within ResponsiveDialog.",
		);
	}
	return isMobile;
}

interface ResponsiveDialogProps {
	children: React.ReactNode;
	open?: boolean;
	onOpenChange?: (open: boolean) => void;
	/** When true, pointer/backdrop dismiss is blocked (Dialog + Drawer). */
	disablePointerDismissal?: boolean;
}

function ResponsiveDialog({
	children,
	open,
	onOpenChange,
	disablePointerDismissal = false,
}: ResponsiveDialogProps) {
	const isMobile = useIsMobile();

	return (
		<ResponsiveDialogContext.Provider value={isMobile}>
			{isMobile ? (
				<Drawer
					open={open}
					onOpenChange={onOpenChange}
					dismissible={!disablePointerDismissal}
				>
					{children}
				</Drawer>
			) : (
				<Dialog
					open={open}
					onOpenChange={onOpenChange}
					disablePointerDismissal={disablePointerDismissal}
				>
					{children}
				</Dialog>
			)}
		</ResponsiveDialogContext.Provider>
	);
}

/** Vaul has no `render` prop, so pass the element through its `asChild` slot. */
function renderAsChild(render: unknown, children: React.ReactNode) {
	if (!React.isValidElement(render)) return children;
	return children === undefined
		? render
		: React.cloneElement(render, undefined, children);
}

function ResponsiveDialogTrigger({
	children,
	render,
	...props
}: React.ComponentProps<typeof DialogTrigger>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerTrigger
				asChild={React.isValidElement(render)}
				{...(props as React.ComponentProps<typeof DrawerTrigger>)}
			>
				{renderAsChild(render, children)}
			</DrawerTrigger>
		);
	}
	return (
		<DialogTrigger render={render} {...props}>
			{children}
		</DialogTrigger>
	);
}

function ResponsiveDialogClose({
	children,
	render,
	...props
}: React.ComponentProps<typeof DialogClose>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerClose
				asChild={React.isValidElement(render)}
				{...(props as React.ComponentProps<typeof DrawerClose>)}
			>
				{renderAsChild(render, children)}
			</DrawerClose>
		);
	}
	return (
		<DialogClose render={render} {...props}>
			{children}
		</DialogClose>
	);
}

const contentShellClass =
	"[&>form]:flex [&>form]:min-h-0 [&>form]:flex-1 [&>form]:flex-col [&>form]:overflow-hidden";

function ResponsiveDialogContent({
	className,
	children,
	showCloseButton = true,
	style,
	...props
}: React.ComponentProps<typeof DialogContent>) {
	const isMobile = useResponsiveDialogIsMobile();

	if (isMobile) {
		return (
			<DrawerContent
				className={cn(
					"max-h-[90dvh] flex flex-col rounded-t-2xl border-t border-line-strong border-x-0 border-b-0 bg-surface shadow-xl shadow-black/30 focus-visible:outline-none",
					contentShellClass,
					resolveClassName(className),
				)}
				style={resolveStyle(style)}
				{...(props as React.ComponentProps<typeof DrawerContent>)}
			>
				{children}
			</DrawerContent>
		);
	}

	return (
		<DialogContent
			className={cn(
				"max-h-[min(90dvh,calc(100vh-3rem))] flex flex-col overflow-hidden gap-0 sm:rounded-xl border border-line-strong bg-surface p-0 text-ink shadow-xl shadow-black/30 sm:max-w-md",
				contentShellClass,
				className,
			)}
			showCloseButton={showCloseButton}
			{...props}
		>
			{children}
		</DialogContent>
	);
}

function ResponsiveDialogHeader({
	className,
	...props
}: React.HTMLAttributes<HTMLDivElement>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerHeader
				className={cn("shrink-0 p-4 border-b border-line", className)}
				{...props}
			/>
		);
	}
	return (
		<DialogHeader
			className={cn("shrink-0 p-4 border-b border-line", className)}
			{...props}
		/>
	);
}

function ResponsiveDialogFooter({
	className,
	...props
}: React.HTMLAttributes<HTMLDivElement>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerFooter
				className={cn(
					"shrink-0 border-t border-line bg-transparent p-4",
					className,
				)}
				{...props}
			/>
		);
	}
	return (
		<DialogFooter
			className={cn(
				"shrink-0 mx-0 mb-0 rounded-none border-t border-line bg-transparent p-4 sm:justify-end",
				className,
			)}
			{...props}
		/>
	);
}

function ResponsiveDialogTitle({
	className,
	...props
}: React.ComponentProps<typeof DialogTitle>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerTitle
				className={resolveClassName(className)}
				{...(props as React.ComponentProps<typeof DrawerTitle>)}
			/>
		);
	}
	return <DialogTitle className={className} {...props} />;
}

function ResponsiveDialogDescription({
	className,
	...props
}: React.ComponentProps<typeof DialogDescription>) {
	const isMobile = useResponsiveDialogIsMobile();
	if (isMobile) {
		return (
			<DrawerDescription
				className={resolveClassName(className)}
				{...(props as React.ComponentProps<typeof DrawerDescription>)}
			/>
		);
	}
	return <DialogDescription className={className} {...props} />;
}

function ResponsiveDialogBody({
	className,
	children,
	...props
}: React.HTMLAttributes<HTMLDivElement>) {
	return (
		<div
			className={cn(
				"flex-1 min-h-0 overflow-y-auto px-4 py-2 space-y-4",
				className,
			)}
			{...props}
		>
			{children}
		</div>
	);
}

export {
	ResponsiveDialog,
	ResponsiveDialogTrigger,
	ResponsiveDialogClose,
	ResponsiveDialogContent,
	ResponsiveDialogHeader,
	ResponsiveDialogFooter,
	ResponsiveDialogTitle,
	ResponsiveDialogDescription,
	ResponsiveDialogBody,
};
