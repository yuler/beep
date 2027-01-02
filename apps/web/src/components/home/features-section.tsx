import { Clock, Code2, Users } from "lucide-react";
import { m } from "@/locale/paraglide/messages";

export function FeaturesSection() {
	const main = [
		[
			"remind",
			m.marketing_feature_1_title(),
			m.marketing_feature_1_description(),
		],
		[
			"monitor",
			m.marketing_feature_2_title(),
			m.marketing_feature_2_description(),
		],
		[
			"notify",
			m.marketing_feature_3_title(),
			m.marketing_feature_3_description(),
		],
	];
	const more = [
		[Clock, m.marketing_feature_4_title(), m.marketing_feature_4_description()],
		[Users, m.marketing_feature_5_title(), m.marketing_feature_5_description()],
		[Code2, m.marketing_feature_6_title(), m.marketing_feature_6_description()],
	] as const;
	return (
		<section
			id="features"
			aria-label={m.marketing_features_title()}
			className="mx-auto max-w-5xl px-6 py-20 text-ink md:py-28"
		>
			<div className="space-y-20 md:space-y-32">
				{main.map(([image, title, body], i) => (
					<article
						key={image}
						className="feature-illustration bg-ground grid items-center gap-7 md:grid-cols-2 md:gap-20"
					>
						<img
							loading="lazy"
							width="960"
							height="640"
							alt=""
							src={`/home/${image}.webp`}
							className={`mx-auto w-full max-w-sm mix-blend-multiply dark:invert dark:mix-blend-screen ${i === 1 ? "md:order-last" : ""}`}
						/>
						<div>
							<span className="font-mono text-xs text-gray">0{i + 1} / 03</span>
							<h2 className="my-4 text-3xl font-semibold tracking-tight md:text-4xl">
								{title}
							</h2>
							<p className="max-w-md text-lg leading-relaxed text-gray">
								{body}
							</p>
						</div>
					</article>
				))}
			</div>
			<div className="mt-20 grid gap-9 border-t border-line pt-12 sm:grid-cols-3">
				{more.map(([Icon, title, body]) => (
					<article key={title}>
						<Icon className="size-5" />
						<h3 className="mt-4 mb-2 text-lg font-semibold">{title}</h3>
						<p className="text-gray">{body}</p>
					</article>
				))}
			</div>
		</section>
	);
}
