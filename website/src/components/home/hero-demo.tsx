import { Check, Pause, Play } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { PhoneFrame } from "@/components/home/phone-frame";
import { InboxScreen, LockScreen } from "@/components/home/phone-screens";
import { useMediaQuery } from "@/hooks/use-media-query";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

type Scene = "typing" | "scheduled" | "notified" | "inbox";

const TYPE_MS = 55;
const SCENE_MS = { typing: 500, scheduled: 1600, notified: 2800, inbox: 3600 };
const NEXT_SCENE: Record<Scene, Scene> = {
	typing: "scheduled",
	scheduled: "notified",
	notified: "inbox",
	inbox: "typing",
};

/** Web prompt → iPhone notification → app inbox, looping while on screen. */
export function HeroDemo() {
	const prompt = m.marketing_demo_prompt();
	const rootRef = useRef<HTMLDivElement>(null);
	const reducedMotion = useMediaQuery("(prefers-reduced-motion: reduce)");
	const [inView, setInView] = useState(false);
	const [paused, setPaused] = useState(false);
	const [scene, setScene] = useState<Scene>("notified");
	const [typed, setTyped] = useState(prompt.length);

	useEffect(() => {
		const node = rootRef.current;
		if (!node) return;
		const observer = new IntersectionObserver(([entry]) =>
			setInView(entry.isIntersecting),
		);
		observer.observe(node);
		return () => observer.disconnect();
	}, []);

	useEffect(() => {
		if (!inView || paused || reducedMotion) return;
		const isTyping = scene === "typing" && typed < prompt.length;
		const timer = window.setTimeout(
			() => {
				if (isTyping) {
					setTyped(typed + 1);
					return;
				}
				const next = NEXT_SCENE[scene];
				if (next === "typing") setTyped(0);
				setScene(next);
			},
			isTyping ? TYPE_MS : SCENE_MS[scene],
		);
		return () => window.clearTimeout(timer);
	}, [inView, paused, reducedMotion, scene, typed, prompt.length]);

	const shown = reducedMotion ? "inbox" : scene;
	const text = reducedMotion ? prompt : prompt.slice(0, typed);
	const showInbox = shown === "inbox";

	return (
		<div ref={rootRef} className="relative mx-auto w-full max-w-[340px]">
			<div
				role="img"
				aria-label={m.marketing_demo_label()}
				className="flex flex-col items-center gap-4"
			>
				<div className="w-full rounded-xl border border-line bg-surface p-3.5 text-left shadow-card">
					<div className="text-xs text-gray">
						{m.marketing_demo_prompt_label()}
					</div>
					<div className="mt-1.5 min-h-10 text-sm leading-5 text-ink">
						{text}
						{shown === "typing" ? (
							<span className="ml-px inline-block h-4 w-px translate-y-0.5 bg-ink" />
						) : null}
					</div>
					<div
						className={cn(
							"mt-2 flex items-center gap-1.5 text-xs text-gray transition-opacity duration-300",
							shown === "typing" && "opacity-0",
						)}
					>
						<Check className="size-3.5 text-success" />
						{m.marketing_demo_parsed()}
					</div>
				</div>

				{/* Phones crop the frame so the heading and CTA keep the first screen. */}
				<div className="h-[330px] overflow-hidden mask-b-from-80% md:h-auto md:mask-none">
					<PhoneFrame>
						<div
							className={cn(
								"absolute inset-0 transition-opacity duration-500",
								showInbox && "opacity-0",
							)}
						>
							<LockScreen notified={shown === "notified" || showInbox} />
						</div>
						<div
							className={cn(
								"absolute inset-0 transition-opacity duration-500",
								!showInbox && "opacity-0",
							)}
						>
							<InboxScreen />
						</div>
					</PhoneFrame>
				</div>
			</div>

			{reducedMotion ? null : (
				<button
					type="button"
					onClick={() => setPaused(!paused)}
					aria-label={
						paused ? m.marketing_demo_play() : m.marketing_demo_pause()
					}
					className="absolute right-0 bottom-0 inline-flex size-11 cursor-pointer items-center justify-center rounded-full border border-line-strong bg-surface text-gray shadow-card hover:text-ink md:size-9"
				>
					{paused ? (
						<Play className="size-3.5" />
					) : (
						<Pause className="size-3.5" />
					)}
				</button>
			)}
		</div>
	);
}
