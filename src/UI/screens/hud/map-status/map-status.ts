import type { UiModule } from '../../../core/ui-module';
import type { VoiceState } from '../../../core/ui-voice-state';
import template from './map-status.njk?template';

export const mapStatusModule: UiModule = {
	id: 'map-status',
	register(context) {
		context.data('voiceStatus', () => ({
			microphone(voice: VoiceState) {
				return voice.routes.find((route) => route.kind === 'proximity') ?? voice;
			},
			voiceLabel(voice: VoiceState) {
				const microphone = this.microphone(voice);
				if (microphone.muted) return 'Мікрофон вимкнено: передавання голосу обмежено';
				if (!microphone.connected) return 'Голосовий зв’язок не підключено';
				if (microphone.transmitting) return 'Голосовий чат активний: мікрофон передає звук';
				return 'Голосовий чат неактивний: мікрофон не передає звук';
			},
		}));
		context.hudComponents.register({ id: 'map-status', region: 'radar-right', order: 0, template });
	},
};
