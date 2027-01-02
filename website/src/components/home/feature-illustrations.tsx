import { m } from "@/locale/paraglide/messages";

export function NaturalLanguageParseIllustration() {
	return (
		<svg
			viewBox="0 0 360 210"
			fill="none"
			aria-hidden="true"
			className="w-full h-auto text-ink"
		>
			{/* Prompt input box */}
			<rect
				x="20"
				y="24"
				width="320"
				height="52"
				rx="6"
				fill="var(--wash)"
				stroke="currentColor"
				strokeWidth="1.5"
			/>
			<text
				x="34"
				y="44"
				fill="var(--gray)"
				fontSize="10"
				fontFamily="monospace"
			>
				beep.yuler.cc &gt;
			</text>
			<text x="34" y="62" fill="currentColor" fontSize="12">
				{m.marketing_reminder_art_input()}
			</text>

			{/* Parser flow lines */}
			<path
				d="M180 76 L180 112"
				stroke="currentColor"
				strokeWidth="1.5"
				className="story-dash-flow"
			/>
			<path d="M180 96 L88 112" stroke="var(--line)" strokeWidth="1.2" />
			<path d="M180 96 L272 112" stroke="var(--line)" strokeWidth="1.2" />

			{/* Parsed structured tokens */}
			<rect
				x="20"
				y="116"
				width="152"
				height="64"
				rx="6"
				fill="var(--ground)"
				stroke="var(--line)"
				strokeWidth="1.2"
			/>
			<circle cx="34" cy="134" r="3.5" fill="var(--warning)" />
			<text
				x="44"
				y="138"
				fill="var(--gray)"
				fontSize="10"
				fontFamily="monospace"
			>
				SCHEDULE AT
			</text>
			<text
				x="34"
				y="162"
				fill="currentColor"
				fontSize="11"
				fontFamily="monospace"
			>
				{m.marketing_reminder_art_time()}
			</text>

			<rect
				x="188"
				y="116"
				width="152"
				height="64"
				rx="6"
				fill="var(--ground)"
				stroke="var(--line)"
				strokeWidth="1.2"
			/>
			<circle cx="202" cy="134" r="3.5" fill="var(--success)" />
			<text
				x="212"
				y="138"
				fill="var(--gray)"
				fontSize="10"
				fontFamily="monospace"
			>
				REPEAT
			</text>
			<text
				x="202"
				y="162"
				fill="currentColor"
				fontSize="11"
				fontFamily="monospace"
			>
				{m.marketing_reminder_art_mode()}
			</text>
		</svg>
	);
}

export function ProbeCatchIllustration() {
	return (
		<svg
			viewBox="0 0 360 220"
			fill="none"
			aria-hidden="true"
			className="w-full h-auto text-ink"
		>
			{/* Radar / Probe target rings (left) */}
			<circle cx="88" cy="110" r="58" stroke="var(--line)" strokeWidth="1.2" />
			<circle
				cx="88"
				cy="110"
				r="38"
				stroke="var(--line)"
				strokeDasharray="3 3"
				strokeWidth="1.2"
			/>
			<circle cx="88" cy="110" r="18" stroke="currentColor" strokeWidth="1.5" />
			{/* Crosshair */}
			<line
				x1="22"
				y1="110"
				x2="154"
				y2="110"
				stroke="var(--line)"
				strokeWidth="1"
			/>
			<line
				x1="88"
				y1="44"
				x2="88"
				y2="176"
				stroke="var(--line)"
				strokeWidth="1"
			/>
			{/* Locked anomaly blip */}
			<circle
				cx="112"
				cy="84"
				r="9"
				fill="var(--danger-soft)"
				stroke="var(--danger)"
				strokeWidth="1.2"
			/>
			<circle
				cx="112"
				cy="84"
				r="4"
				fill="var(--danger)"
				className="story-pulse-danger"
			/>

			{/* Connector arrow */}
			<line
				x1="152"
				y1="110"
				x2="180"
				y2="110"
				stroke="currentColor"
				strokeWidth="1.5"
				className="story-dash-flow"
			/>

			{/* Beeper inspector card (right) */}
			<rect
				x="182"
				y="50"
				width="154"
				height="120"
				rx="6"
				fill="var(--wash)"
				stroke="currentColor"
				strokeWidth="1.5"
			/>
			<text
				x="196"
				y="72"
				fill="var(--gray)"
				fontSize="10"
				fontFamily="monospace"
			>
				BEEPER · site-uptime
			</text>
			{/* Status transition: OK -> ALERTING */}
			<rect
				x="196"
				y="84"
				width="34"
				height="18"
				rx="6"
				fill="var(--ground)"
				stroke="var(--line)"
				strokeWidth="1"
			/>
			<text
				x="213"
				y="96"
				textAnchor="middle"
				fill="var(--gray)"
				fontSize="9"
				fontFamily="monospace"
			>
				OK
			</text>
			<line
				x1="236"
				y1="93"
				x2="250"
				y2="93"
				stroke="var(--gray)"
				strokeWidth="1.2"
			/>
			<rect
				x="254"
				y="84"
				width="68"
				height="18"
				rx="6"
				fill="var(--danger-soft)"
				stroke="var(--danger)"
				strokeWidth="1"
			/>
			<text
				x="288"
				y="96"
				textAnchor="middle"
				fill="var(--danger)"
				fontSize="9"
				fontFamily="monospace"
			>
				ALERTING
			</text>

			{/* Consecutive run dots (2 errors) */}
			<text
				x="196"
				y="124"
				fill="var(--gray)"
				fontSize="10"
				fontFamily="monospace"
			>
				example.com · 5 min
			</text>
			<circle cx="199" cy="138" r="4" fill="var(--success)" />
			<circle cx="213" cy="138" r="4" fill="var(--success)" />
			<circle cx="227" cy="138" r="4" fill="var(--success)" />
			<circle cx="241" cy="138" r="4" fill="var(--warning)" />
			<circle cx="255" cy="138" r="4" fill="var(--danger)" />
			<circle
				cx="269"
				cy="138"
				r="4.5"
				fill="var(--danger)"
				className="story-pulse-danger"
			/>

			<text
				x="196"
				y="158"
				fill="currentColor"
				fontSize="10"
				fontFamily="monospace"
			>
				2/2 failed → alert
			</text>
		</svg>
	);
}
