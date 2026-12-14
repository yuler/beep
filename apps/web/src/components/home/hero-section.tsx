import { useNavigate } from "@tanstack/react-router";
import { ArrowUp, Check, Play } from "lucide-react";
import { lazy, Suspense, useEffect, useState } from "react";
import {
	ResponsiveDialog,
	ResponsiveDialogBody,
	ResponsiveDialogContent,
	ResponsiveDialogTitle,
} from "@/components/ui/responsive-dialog";
import { useMe } from "@/lib/auth/use-me";
import { m } from "@/locale/paraglide/messages";

const QuickCreate = lazy(async () => ({
	default: (await import("@/components/beeps/beep-quick-create"))
		.BeepQuickCreate,
}));
const draftKey = "beep.home.draft";
export function HeroSection() {
	const { me } = useMe();
	const navigate = useNavigate();
	const [text, setText] = useState("");
	const [open, setOpen] = useState(false);
	const [created, setCreated] = useState(false);
	const [selectedSlug, setSelectedSlug] = useState("");
	const accounts = me?.accounts ?? [];
	const slug =
		accounts.length === 1
			? accounts[0].slug
			: (accounts.find((account) => account.slug === selectedSlug)?.slug ?? "");
	const samples: string[] = [
		m.marketing_sample_a(),
		m.marketing_sample_b(),
		m.marketing_sample_c(),
	];
	const times = [
		m.marketing_time_a(),
		m.marketing_time_b(),
		m.marketing_time_c(),
	];
	const preview = times[samples.indexOf(text.trim())];
	useEffect(() => {
		if (!me || window.location.hash !== "#compose") return;
		const draft = sessionStorage.getItem(draftKey);
		if (!draft) return;
		sessionStorage.removeItem(draftKey);
		setText(draft);
		setOpen(true);
	}, [me]);
	function review() {
		if (!text.trim()) return;
		if (me) {
			setOpen(true);
			return;
		}
		sessionStorage.setItem(draftKey, text.trim());
		void navigate({
			to: "/sign",
			search: { return_to: `${window.location.pathname}#compose` },
		});
	}
	return (
		<section className="mx-auto max-w-5xl px-5 pt-16 text-center text-ink md:pt-24">
			<h1 className="text-balance text-[clamp(2.1rem,6vw,4.75rem)] font-semibold leading-tight tracking-[-0.055em]">
				{m.marketing_hero_title()}
			</h1>
			<p className="mx-auto mt-4 text-balance text-base text-gray md:text-xl">
				{m.marketing_hero_description()}
			</p>
			<form
				className="mx-auto mt-9 max-w-2xl"
				onSubmit={(e) => {
					e.preventDefault();
					review();
				}}
			>
				<div className="flex items-end rounded-2xl border border-line-strong bg-surface p-3 shadow-card focus-within:ring-2 focus-within:ring-ink/20">
					<textarea
						rows={2}
						value={text}
						onChange={(e) => {
							setCreated(false);
							setText(e.target.value);
						}}
						onKeyDown={(e) => {
							if (
								e.key === "Enter" &&
								!e.shiftKey &&
								!e.nativeEvent.isComposing
							) {
								e.preventDefault();
								review();
							}
						}}
						className="min-w-0 flex-1 resize-none p-2 text-lg outline-none placeholder:text-gray"
						placeholder={m.marketing_hero_prompt_placeholder()}
						aria-label={m.marketing_hero_prompt_placeholder()}
					/>
					<button
						disabled={!text.trim()}
						type="submit"
						aria-label={m.marketing_continue()}
						className="grid size-10 place-items-center rounded-full bg-ink text-ground disabled:opacity-40"
					>
						<ArrowUp />
					</button>
				</div>
				<div className="mt-4 flex flex-wrap justify-center gap-2">
					{samples.map((sample) => (
						<button
							key={sample}
							type="button"
							onClick={() => {
								setText(sample);
								setCreated(false);
							}}
							className="rounded-full border border-line px-3 py-2 text-xs text-gray hover:bg-wash hover:text-ink"
						>
							{sample}
						</button>
					))}
				</div>
				<div aria-live="polite" className="mt-4 min-h-6 text-sm text-gray">
					{created ? (
						<span>
							<Check className="inline size-4" /> {m.marketing_created()}
						</span>
					) : (
						preview && (
							<span>
								{m.marketing_preview()} · {preview}
							</span>
						)
					)}
				</div>
			</form>
			<ResponsiveDialog open={open} onOpenChange={setOpen}>
				<ResponsiveDialogContent className="sm:max-w-2xl">
					<ResponsiveDialogTitle className="p-4">
						{m.marketing_continue()}
					</ResponsiveDialogTitle>
					<ResponsiveDialogBody className="pb-6">
						{me && accounts.length === 0 && <p>{m.account_no_accounts()}</p>}
						{accounts.length > 1 && (
							<label>
								{m.marketing_workspace()}{" "}
								<select
									className="mb-4 rounded-md border border-line bg-surface p-2"
									value={slug}
									onChange={(e) => setSelectedSlug(e.target.value)}
								>
									<option value="" disabled>
										—
									</option>
									{accounts.map((a) => (
										<option key={a.id} value={a.slug}>
											{a.name}
										</option>
									))}
								</select>
							</label>
						)}
						{open && slug && (
							<Suspense fallback="…">
								<QuickCreate
									key={slug}
									slug={slug}
									initialPrompt={text.trim()}
									onCreated={() => {
										setOpen(false);
										setCreated(true);
										setText("");
									}}
								/>
							</Suspense>
						)}
					</ResponsiveDialogBody>
				</ResponsiveDialogContent>
			</ResponsiveDialog>
			<Demo />
		</section>
	);
}
function Demo() {
	const [playing, setPlaying] = useState(false);
	return (
		<div className="relative mx-auto mt-8 aspect-video max-w-4xl overflow-hidden rounded-2xl border border-line bg-wash shadow-card">
			{playing ? (
				<video
					controls
					autoPlay
					playsInline
					muted
					aria-label={m.marketing_demo()}
					src="/home/demo.mp4"
					className="size-full"
				/>
			) : (
				<button
					type="button"
					onClick={() => setPlaying(true)}
					className="group relative grid size-full place-items-center"
				>
					<img
						src="/home/poster.webp"
						className="absolute inset-0 size-full object-cover"
						alt=""
					/>
					<span className="absolute inset-0 bg-black/15" />
					<span className="relative flex items-center gap-3 rounded-full bg-black px-6 py-4 text-sm font-medium text-white shadow-xl transition-transform motion-safe:group-hover:scale-105">
						<Play size={17} fill="currentColor" />
						{m.marketing_demo()}
					</span>
				</button>
			)}
		</div>
	);
}
