import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
	chatMessageStyle,
	chatMessageTypes,
	chatTypeBadgeStyle,
	chatTypeOptionStyle,
	defaultChatMessageType,
	formatChatMessageText,
} from '../../src/UI/screens/hud/chat/chat-presentation';

test('chat message types come from the presentation catalogue', () => {
	assert.deepEqual(chatMessageTypes, ['ic', 'me', 'do', 'try', 'ooc']);
	assert.equal(defaultChatMessageType, 'ic');
});

test('DO, ME and TRY text casing and punctuation follow their catalogue rules', () => {
	assert.equal(formatChatMessageText('do', '  двері відчинені!?  '), 'Двері відчинені.');
	assert.equal(formatChatMessageText('me', 'Відкриває двері'), 'відкриває двері.');
	assert.equal(formatChatMessageText('try', 'ПІДНІМАЄ предмет...'), 'пІДНІМАЄ предмет.');
	assert.equal(formatChatMessageText('ic', '  Привіт!  '), 'Привіт!');
	assert.equal(formatChatMessageText('ooc', '  Як справи?  '), 'Як справи?');
});

test('OOC presentation stays grayscale across message and type selector', () => {
	const styles = [chatMessageStyle('ooc'), chatTypeBadgeStyle('ooc'), chatTypeOptionStyle('ooc', true)];
	assert.ok(styles.every((style) => style.includes('148 155 164') || style.includes('#d2d5d9')));
	assert.ok(styles.every((style) => !/(?:f43f5e|ec4899|0284c7|3b82f6|10b981|a855f7)/iu.test(style)));
});
