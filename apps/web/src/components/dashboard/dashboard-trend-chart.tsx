import { Area, AreaChart, CartesianGrid, XAxis, YAxis } from "recharts";
import {
	Card,
	CardContent,
	CardDescription,
	CardHeader,
	CardTitle,
} from "@/components/ui/card";
import {
	type ChartConfig,
	ChartContainer,
	ChartTooltip,
	ChartTooltipContent,
} from "@/components/ui/chart";
import { Segmented } from "@/components/ui/segmented";
import type { DashboardChart } from "@/lib/api/dashboard";

const chartConfig = {
	success: {
		label: "Successful",
		color: "var(--success)",
	},
	failure: {
		label: "Failed / Alert",
		color: "var(--danger)",
	},
} satisfies ChartConfig;

export function DashboardTrendChart({
	chart,
	onRangeChange,
	isLoading,
}: {
	chart: DashboardChart;
	onRangeChange: (range: "24h" | "7d") => void;
	isLoading?: boolean;
}) {
	const hasData = chart.points.some((p) => p.total > 0);

	return (
		<Card>
			<CardHeader className="flex flex-row items-center justify-between gap-4 pb-2">
				<div>
					<CardTitle className="type-app-title font-semibold text-ink">
						Execution & Health Trends
					</CardTitle>
					<CardDescription className="type-meta text-gray">
						{chart.range === "24h"
							? "Hourly performance and failure rate over the past 24 hours"
							: "Daily execution volume and system stability over the last 7 days"}
					</CardDescription>
				</div>
				<Segmented
					value={chart.range}
					onChange={onRangeChange}
					className="w-auto shrink-0"
					items={[
						{ value: "24h", label: "24h", disabled: isLoading },
						{ value: "7d", label: "7d", disabled: isLoading },
					]}
				/>
			</CardHeader>
			<CardContent className="pt-4">
				{!hasData ? (
					<div className="flex h-56 flex-col items-center justify-center rounded-lg border border-line bg-wash/50 text-gray">
						<p className="text-sm font-normal text-ink">
							No activity recorded yet
						</p>
						<p className="type-meta text-gray">
							Triggers, probe health checks, and runner runs will show here.
						</p>
					</div>
				) : (
					<ChartContainer
						config={chartConfig}
						className="h-56 w-full aspect-auto"
					>
						<AreaChart
							data={chart.points}
							margin={{ top: 8, right: 12, left: -20, bottom: 0 }}
						>
							<defs>
								<linearGradient id="fillSuccess" x1="0" y1="0" x2="0" y2="1">
									<stop
										offset="5%"
										stopColor="var(--success)"
										stopOpacity={0.2}
									/>
									<stop
										offset="95%"
										stopColor="var(--success)"
										stopOpacity={0.0}
									/>
								</linearGradient>
								<linearGradient id="fillFailure" x1="0" y1="0" x2="0" y2="1">
									<stop
										offset="5%"
										stopColor="var(--danger)"
										stopOpacity={0.2}
									/>
									<stop
										offset="95%"
										stopColor="var(--danger)"
										stopOpacity={0.0}
									/>
								</linearGradient>
							</defs>
							<CartesianGrid
								strokeDasharray="2 2"
								vertical={false}
								stroke="var(--line)"
							/>
							<XAxis
								dataKey="label"
								tickLine={false}
								axisLine={false}
								tickMargin={8}
								fontSize={11}
								stroke="var(--gray)"
							/>
							<YAxis
								tickLine={false}
								axisLine={false}
								fontSize={11}
								allowDecimals={false}
								stroke="var(--gray)"
							/>
							<ChartTooltip
								content={
									<ChartTooltipContent
										indicator="line"
										labelFormatter={(_, payload) => {
											const point = payload?.[0]?.payload as
												| (typeof chart.points)[number]
												| undefined;
											return point
												? `${point.label} (${point.total} total)`
												: "";
										}}
									/>
								}
							/>
							<Area
								type="monotone"
								dataKey="success"
								name="Successful"
								stroke="var(--success)"
								strokeWidth={1.5}
								fill="url(#fillSuccess)"
							/>
							<Area
								type="monotone"
								dataKey="failure"
								name="Failed / Alert"
								stroke="var(--danger)"
								strokeDasharray="3 3"
								strokeWidth={1.5}
								fill="url(#fillFailure)"
							/>
						</AreaChart>
					</ChartContainer>
				)}
			</CardContent>
		</Card>
	);
}
