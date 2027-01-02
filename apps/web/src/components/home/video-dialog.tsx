import { Play } from "lucide-react";
import {
	ResponsiveDialog,
	ResponsiveDialogBody,
	ResponsiveDialogContent,
	ResponsiveDialogDescription,
	ResponsiveDialogHeader,
	ResponsiveDialogTitle,
	ResponsiveDialogTrigger,
} from "@/components/ui/responsive-dialog";
import { DEMO_VIDEO } from "@/config";
import { m } from "@/locale/paraglide/messages";

/** The MP4 is requested only once the dialog opens. */
export function VideoDialog() {
	if (!DEMO_VIDEO) return null;

	return (
		<ResponsiveDialog>
			<ResponsiveDialogTrigger
				render={
					<button
						type="button"
						className="inline-flex min-h-11 cursor-pointer items-center gap-2.5 self-start rounded-lg text-sm font-medium text-ink hover:opacity-80"
					/>
				}
			>
				<span className="inline-flex size-8 items-center justify-center rounded-full border border-line-strong bg-surface shadow-card">
					<Play className="size-3.5 fill-current" aria-hidden="true" />
				</span>
				{m.marketing_cta_video()}
			</ResponsiveDialogTrigger>
			<ResponsiveDialogContent className="sm:max-w-4xl">
				<ResponsiveDialogHeader>
					<ResponsiveDialogTitle>
						{m.marketing_video_title()}
					</ResponsiveDialogTitle>
					<ResponsiveDialogDescription>
						{m.marketing_video_description()}
					</ResponsiveDialogDescription>
				</ResponsiveDialogHeader>
				<ResponsiveDialogBody className="pb-4">
					{/* biome-ignore lint/a11y/useMediaCaption: the demo has no speech */}
					<video
						src={DEMO_VIDEO.src}
						poster={DEMO_VIDEO.poster}
						controls
						autoPlay
						playsInline
						className="aspect-video w-full rounded-lg bg-black"
					/>
				</ResponsiveDialogBody>
			</ResponsiveDialogContent>
		</ResponsiveDialog>
	);
}
