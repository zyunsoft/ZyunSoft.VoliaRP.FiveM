import type { UiModule } from '../../../core/ui-module';
import template from './bodycam.njk?template';

interface BodycamPlaceholder {
	startedAt: number;
	startedTimestamp: number;
	now: number;
	timerId: number | null;
	init(): void;
	destroy(): void;
	elapsed(): string;
	startedDateTime(): string;
}

function twoDigits(value: number): string {
	return String(value).padStart(2, '0');
}

function formatTimestamp(timestamp: number): string {
	const options: Intl.DateTimeFormatOptions = {
		day: '2-digit',
		month: '2-digit',
		year: 'numeric',
		hour: '2-digit',
		minute: '2-digit',
		second: '2-digit',
		hourCycle: 'h23',
	};
	for (const timeZone of ['Europe/Kyiv', 'Europe/Kiev']) {
		try {
			const parts = new Intl.DateTimeFormat('uk-UA', { ...options, timeZone }).formatToParts(timestamp);
			const part = (type: Intl.DateTimeFormatPartTypes) => parts.find((value) => value.type === type)?.value ?? '';
			const formatted = `${part('day')}.${part('month')}.${part('year')} ${part('hour')}:${part('minute')}:${part('second')}`;
			if (/^\d{2}\.\d{2}\.\d{4} \d{2}:\d{2}:\d{2}$/.test(formatted)) return formatted;
		} catch {
			// Старі версії CEF можуть не знати назву часової зони Europe/Kyiv.
		}
	}

	const localDate = new Date(timestamp);
	return `${twoDigits(localDate.getDate())}.${twoDigits(localDate.getMonth() + 1)}.${localDate.getFullYear()} ${twoDigits(localDate.getHours())}:${twoDigits(localDate.getMinutes())}:${twoDigits(localDate.getSeconds())}`;
}

function createBodycamPlaceholder(): BodycamPlaceholder {
	return {
		startedAt: performance.now(),
		startedTimestamp: Date.now(),
		now: performance.now(),
		timerId: null,
		init() {
			this.startedAt = performance.now();
			this.startedTimestamp = Date.now();
			this.now = this.startedAt;
			this.timerId = window.setInterval(() => {
				this.now = performance.now();
			}, 1000);
		},
		destroy() {
			if (this.timerId !== null) window.clearInterval(this.timerId);
			this.timerId = null;
		},
		elapsed() {
			const totalSeconds = Math.max(0, Math.floor((this.now - this.startedAt) / 1000));
			const hours = Math.floor(totalSeconds / 3600);
			const minutes = Math.floor((totalSeconds % 3600) / 60);
			const seconds = totalSeconds % 60;
			return `${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}`;
		},
		startedDateTime() {
			return formatTimestamp(this.startedTimestamp);
		},
	};
}

export const bodycamModule: UiModule = {
	id: 'bodycam',
	register(context) {
		context.data('bodycamPlaceholder', createBodycamPlaceholder);
		context.hudComponents.register({ id: 'bodycam', region: 'radar-top', order: 0, template });
	},
};
