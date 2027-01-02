import { Check, Clock, SquareTerminal, Users2 } from "lucide-react";
import type { ReactNode } from "react";
import {
	NaturalLanguageParseIllustration,
	ProbeCatchIllustration,
} from "@/components/home/feature-illustrations";
import { PhoneNotification } from "@/components/home/phone-frame";
import { Card } from "@/components/ui/card";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

const extras = [
	{
		icon: Clock,
		title: m.marketing_feature_cron_title,
		description: m.marketing_feature_cron_description,
	},
	{
		icon: Users2,
		title: m.marketing_feature_team_title,
		description: m.marketing_feature_team_description,
	},
	{
		icon: SquareTerminal,
		title: m.marketing_feature_api_title,
		description: m.marketing_feature_api_description,
	},
] as const;

export function FeaturesSection() {
	return (
		<section
			id="features"
			className="scroll-mt-14 border-t border-line bg-ground py-14 text-ink md:py-20"
		>
			<div className="mx-auto max-w-[1080px] px-4 md:px-6 lg:px-8">
				<div className="max-w-xl">
					<h2 className="text-2xl font-semibold tracking-[-0.02em] sm:text-3xl">
						{m.marketing_features_title()}
					</h2>
					<p className="mt-3 text-base text-gray">
						{m.marketing_features_description()}
					</p>
				</div>

				<div className="mt-10 flex flex-col gap-14 md:mt-14 md:gap-20">
					<FeatureRow
						kicker={m.marketing_feature_reminder_kicker()}
						title={m.marketing_feature_reminder_title()}
						description={m.marketing_feature_reminder_description()}
						points={[
							m.marketing_feature_reminder_point_1(),
							m.marketing_feature_reminder_point_2(),
						]}
					>
						<NaturalLanguageParseIllustration />
					</FeatureRow>
					<FeatureRow
						reverse
						kicker={m.marketing_feature_probe_kicker()}
						title={m.marketing_feature_probe_title()}
						description={m.marketing_feature_probe_description()}
						points={[
							m.marketing_feature_probe_point_1(),
							m.marketing_feature_probe_point_2(),
							m.marketing_feature_probe_point_3(),
						]}
					>
						<ProbeCatchIllustration />
					</FeatureRow>
					<FeatureRow
						kicker={m.marketing_feature_app_kicker()}
						title={m.marketing_feature_app_title()}
						description={m.marketing_feature_app_description()}
						points={[
							m.marketing_feature_app_point_1(),
							m.marketing_feature_app_point_2(),
							m.marketing_feature_app_point_3(),
						]}
					>
						<NotificationActionsIllustration />
					</FeatureRow>
				</div>

				<div className="mt-14 grid gap-4 md:mt-20 md:grid-cols-3">
					{extras.map(({ icon: Icon, title, description }) => (
						<Card key={title()} className="gap-0 p-5">
							<Icon className="size-4.5 text-ink" aria-hidden="true" />
							<h3 className="mt-3 text-base font-semibold text-ink">
								{title()}
							</h3>
							<p className="mt-1.5 text-sm leading-relaxed text-gray">
								{description()}
							</p>
						</Card>
					))}
				</div>
			</div>
		</section>
	);
}

function FeatureRow({
	kicker,
	title,
	description,
	points,
	reverse,
	children,
}: {
	kicker: string;
	title: string;
	description: string;
	points: string[];
	reverse?: boolean;
	children: ReactNode;
}) {
	return (
		<div className="grid items-center gap-6 md:grid-cols-2 md:gap-12">
			<div className={cn(reverse && "md:order-2")}>
				<p className="text-sm font-medium text-gray">{kicker}</p>
				<h3 className="mt-2 text-xl font-semibold tracking-[-0.02em] text-balance text-ink sm:text-2xl">
					{title}
				</h3>
				<p className="mt-3 text-base leading-relaxed text-gray">
					{description}
				</p>
				<ul className="mt-5 space-y-2.5">
					{points.map((point) => (
						<li key={point} className="flex items-center gap-2.5 text-sm">
							<Check className="size-4 shrink-0 text-gray" aria-hidden="true" />
							{point}
						</li>
					))}
				</ul>
			</div>
			<div className="rounded-xl border border-line bg-surface p-3 shadow-card sm:p-5">
				{children}
			</div>
		</div>
	);
}

function NotificationActionsIllustration() {
	const actions = [
		m.marketing_demo_action_read(),
		m.marketing_demo_action_later(),
		m.marketing_demo_action_open(),
	];

	return (
		<div
			aria-hidden="true"
			className="mx-auto flex max-w-[300px] flex-col gap-2 py-4 sm:py-6"
		>
			<PhoneNotification
				title={m.marketing_demo_down_title()}
				body={m.marketing_demo_down_body()}
			/>
			<div className="divide-y divide-line rounded-2xl border border-line bg-wash text-sm text-ink">
				{actions.map((action) => (
					<div key={action} className="px-4 py-3">
						{action}
					</div>
				))}
			</div>
		</div>
	);
}
