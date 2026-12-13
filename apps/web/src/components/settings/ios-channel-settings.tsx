import { Loader2, Send, Smartphone, Trash2 } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { confirm } from "@/components/confirm-dialog";
import { Button } from "@/components/ui/button";
import {
	Card,
	CardContent,
	CardDescription,
	CardHeader,
	CardTitle,
} from "@/components/ui/card";
import {
	type Channel,
	deleteChannel,
	fetchChannels,
	testChannel,
} from "@/lib/api/channels";
import { ApiError } from "@/lib/api/client";
import { translateError } from "@/lib/i18n-labels";
import { m } from "@/locale/paraglide/messages";

export function IosChannelSettings({ slug }: { slug: string }) {
	const [channels, setChannels] = useState<Channel[]>([]);
	const [loading, setLoading] = useState(true);
	const [testingId, setTestingId] = useState<string | null>(null);
	const [deletingId, setDeletingId] = useState<string | null>(null);
	const [testSentId, setTestSentId] = useState<string | null>(null);
	const [error, setError] = useState<string | null>(null);
	const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

	useEffect(() => {
		return () => {
			if (timerRef.current) clearTimeout(timerRef.current);
		};
	}, []);

	useEffect(() => {
		setLoading(true);
		setError(null);
		let cancelled = false;
		void (async () => {
			try {
				const data = await fetchChannels(slug, "ios");
				if (cancelled) return;
				setChannels(data.filter((ch) => ch.kind === "ios"));
			} catch (err) {
				if (cancelled) return;
				setError(err instanceof ApiError ? err.message : translateError(err));
			} finally {
				if (!cancelled) setLoading(false);
			}
		})();
		return () => {
			cancelled = true;
		};
	}, [slug]);

	async function handleDelete(id: string) {
		if (deletingId || testingId) return;
		if (!(await confirm(m.channels_ios_remove_confirm()))) return;
		setDeletingId(id);
		try {
			await deleteChannel(slug, id);
			const data = await fetchChannels(slug, "ios");
			setChannels(data.filter((ch) => ch.kind === "ios"));
		} catch (err) {
			setError(err instanceof ApiError ? err.message : translateError(err));
		} finally {
			setDeletingId(null);
		}
	}

	async function handleTest(id: string) {
		if (testingId || deletingId) return;
		setError(null);
		setTestingId(id);
		try {
			await testChannel(slug, id);
			setTestSentId(id);
			if (timerRef.current) clearTimeout(timerRef.current);
			timerRef.current = setTimeout(() => {
				setTestSentId((current) => (current === id ? null : current));
			}, 3000);
		} catch (err) {
			setError(err instanceof ApiError ? err.message : translateError(err));
		} finally {
			setTestingId(null);
		}
	}

	return (
		<Card className="max-w-2xl">
			<CardHeader>
				<CardTitle className="flex items-center gap-2">
					<Smartphone className="size-5" />
					{m.channels_ios_title()}
				</CardTitle>
				<CardDescription>{m.channels_ios_desc()}</CardDescription>
			</CardHeader>
			<CardContent className="flex flex-col gap-4">
				<p className="text-xs text-muted-foreground">{m.channels_ios_hint()}</p>
				{error ? (
					<p className="text-sm text-danger" role="alert">
						{error}
					</p>
				) : null}
				{loading ? (
					<p className="text-sm text-muted-foreground">
						{m.channels_loading()}
					</p>
				) : channels.length === 0 ? (
					<p className="text-sm text-muted-foreground">
						{m.channels_ios_empty()}
					</p>
				) : (
					<ul className="flex flex-col gap-3">
						{channels.map((ch) => (
							<li
								key={ch.id}
								className="flex items-center justify-between gap-3 rounded-lg border border-line bg-wash/50 px-3 py-2"
							>
								<div className="min-w-0">
									<div className="truncate font-medium text-sm text-ink">
										{ch.name}
									</div>
									<div className="text-xs text-gray">
										{ch.is_online
											? m.channels_active()
											: ch.last_seen_at
												? m.channels_last_active({
														time: new Date(ch.last_seen_at).toLocaleString(),
													})
												: m.channels_never_connected()}
									</div>
								</div>
								<div className="flex shrink-0 items-center gap-1.5">
									<Button
										type="button"
										variant="ghost"
										size="xs"
										disabled={testingId === ch.id || deletingId === ch.id}
										onClick={() => void handleTest(ch.id)}
									>
										{testingId === ch.id ? (
											<Loader2 className="size-3.5 animate-spin" />
										) : (
											<Send className="size-3.5" />
										)}
										<span>
											{testSentId === ch.id
												? m.channels_sent()
												: m.channels_test()}
										</span>
									</Button>
									<Button
										type="button"
										variant="ghost"
										size="xs"
										disabled={deletingId === ch.id || testingId === ch.id}
										onClick={() => void handleDelete(ch.id)}
									>
										{deletingId === ch.id ? (
											<Loader2 className="size-3.5 animate-spin" />
										) : (
											<Trash2 className="size-3.5" />
										)}
									</Button>
								</div>
							</li>
						))}
					</ul>
				)}
			</CardContent>
		</Card>
	);
}
