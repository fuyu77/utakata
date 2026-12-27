import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

const clear = vi.hoisted(() => vi.fn());

vi.mock('@hotwired/turbo-rails', () => ({
  Turbo: { cache: { clear } },
}));

import BlockController from '../../../app/assets/javascripts/controllers/block_controller';
import { startStimulus } from '../helpers/stimulus';

describe('BlockController', () => {
  let application;
  let element;

  beforeEach(async () => {
    document.body.innerHTML = `
      <form data-controller="block" data-action="turbo:submit-end->block#clearCache"></form>
    `;
    ({ application, element } = await startStimulus('block', BlockController));
  });

  afterEach(() => {
    application?.stop();
    vi.clearAllMocks();
  });

  describe('clearCache', () => {
    it('ブロックに成功したらTurboのキャッシュを消す', () => {
      element.dispatchEvent(
        new CustomEvent('turbo:submit-end', { detail: { success: true } }),
      );

      expect(clear).toHaveBeenCalledOnce();
    });

    it('ブロックに失敗したらTurboのキャッシュを残す', () => {
      element.dispatchEvent(
        new CustomEvent('turbo:submit-end', { detail: { success: false } }),
      );

      expect(clear).not.toHaveBeenCalled();
    });
  });
});
