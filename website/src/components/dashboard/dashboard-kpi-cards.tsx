import { Activity, Bell, Radio, Server } from "lucide-react";
import { Card, CardContent } from "@/components/ui/card";
import { StatusPill } from "@/components/ui/status-pill";
import type { DashboardStats } from "@/lib/api/dashboard";

export function DashboardKpiCards({ stats }: { stats: DashboardStats }) {
	const { executions, beeps, beepers, runners } = stats;

	const healthTone =
		executions.total === 0
			? "muted"
			: executions.success_rate >= 99
				? "success"
				: executions.success_rate >= 90
					? "warning"
					: "danger";

	const beeperTone =
		beepers.total === 0
			? "neutral"
			: beepers.alerting > 0
				? "danger"
				: "success";

	const runnerTone =
		runners.total === 0
			? "neutral"
			: runners.online === runners.total
				? "success"
				: runners.online === 0
					? "danger"
					: "warning";

	const toneText = {
		success: "text-success",
		warning: "text-warning",
		danger: "text-danger",
		neutral: "text-ink",
	} as const;

	return (
		<div className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
			{/* Executions & Success Rate */}
			<Card size="sm">
				<CardContent className="flex flex-col justify-between gap-2.5 p-3.5 sm:p-4">
					<div className="flex items-center justify-between">
						<span className="type-kicker">Total Executions</span>
						<div className="flex size-7 items-center justify-center rounded-lg border border-line bg-wash text-gray">
							<Activity className="size-3.5" />
						</div>
					</div>
					<div className="flex flex-col gap-1.5">
						<span className="text-2xl font-semibold tracking-[-0.02em] tabular-nums text-ink">
							{executions.total.toLocaleString()}
						</span>
						<div className="flex flex-wrap items-center gap-2">
							<StatusPill
								label={`${executions.success_rate}% success`}
								tone={healthTone}
							/>
							<span className="type-meta text-xs text-gray">
								{executions.failure_count > 0
									? `${executions.failure_count} failed`
									: "0 failures"}
							</span>
						</div>
					</div>
				</CardContent>
			</Card>

			{/* Beeps Status */}
			<Card size="sm">
				<CardContent className="flex flex-col justify-between gap-2.5 p-3.5 sm:p-4">
					<div className="flex items-center justify-between">
						<span className="type-kicker">Active Beeps</span>
						<div className="flex size-7 items-center justify-center rounded-lg border border-line bg-wash text-gray">
							<Bell className="size-3.5" />
						</div>
					</div>
					<div className="flex flex-col gap-1.5">
						<span className="text-2xl font-semibold tracking-[-0.02em] tabular-nums text-ink">
							{beeps.active}
						</span>
						<span className="type-meta text-xs text-gray">
							{beeps.due_today} due today • {beeps.firing} firing
						</span>
					</div>
				</CardContent>
			</Card>

			{/* Beepers Health */}
			<Card size="sm">
				<CardContent className="flex flex-col justify-between gap-2.5 p-3.5 sm:p-4">
					<div className="flex items-center justify-between">
						<span className="type-kicker">Beepers Probes</span>
						<div className="flex size-7 items-center justify-center rounded-lg border border-line bg-wash text-gray">
							<Radio className="size-3.5" />
						</div>
					</div>
					<div className="flex flex-col gap-1.5">
						<div className="flex items-baseline gap-2">
							<span
								className={`text-2xl font-semibold tracking-[-0.02em] tabular-nums ${toneText[beeperTone]}`}
							>
								{beepers.healthy} / {beepers.total}
							</span>
							<span className="type-meta text-xs text-gray">healthy</span>
						</div>
						<div className="flex items-center gap-1.5">
							<StatusPill
								label={
									beepers.alerting > 0
										? `${beepers.alerting} alerting`
										: "All healthy"
								}
								tone={beeperTone === "neutral" ? "muted" : beeperTone}
							/>
						</div>
					</div>
				</CardContent>
			</Card>

			{/* Runners */}
			<Card size="sm">
				<CardContent className="flex flex-col justify-between gap-2.5 p-3.5 sm:p-4">
					<div className="flex items-center justify-between">
						<span className="type-kicker">Runners & Nodes</span>
						<div className="flex size-7 items-center justify-center rounded-lg border border-line bg-wash text-gray">
							<Server className="size-3.5" />
						</div>
					</div>
					<div className="flex flex-col gap-1.5">
						<div className="flex items-baseline gap-2">
							<span
								className={`text-2xl font-semibold tracking-[-0.02em] tabular-nums ${toneText[runnerTone]}`}
							>
								{runners.online} / {runners.total}
							</span>
							<span className="type-meta text-xs text-gray">online</span>
						</div>
						<span className="type-meta text-xs text-gray">
							{runners.active_jobs} configured job
							{runners.active_jobs === 1 ? "" : "s"}
						</span>
					</div>
				</CardContent>
			</Card>
		</div>
	);
}
