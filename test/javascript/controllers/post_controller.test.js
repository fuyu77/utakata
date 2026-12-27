import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import PostController from '../../../app/assets/javascripts/controllers/post_controller';
import { startStimulus } from '../helpers/stimulus';

describe('PostController', () => {
  let application;
  let controller;
  let input;
  let preview;

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="post">
        <textarea data-post-target="input">春<tate>一</tate></textarea>
        <div data-post-target="preview"></div>
      </div>
    `;
    ({ application, controller } = await startStimulus('post', PostController));
    input = controller.inputTarget;
    preview = controller.previewTarget;
  });

  afterEach(() => application.stop());

  describe('initialize', () => {
    it('初期表示で縦中横の記法をプレビューへ反映する', () => {
      expect(preview.innerHTML).toBe('春<span class="tate">一</span>');
    });
  });

  describe('input', () => {
    it('入力欄の内容を読み書きする', () => {
      input.value = '春の歌';
      expect(controller.input).toBe('春の歌');

      controller.input = '夏の歌';
      expect(input.value).toBe('夏の歌');
    });
  });

  describe('preview', () => {
    it('指定したHTMLでプレビューを置き換える', () => {
      controller.preview = '<ruby>春<rt>はる</rt></ruby>';

      expect(preview.innerHTML).toBe('<ruby>春<rt>はる</rt></ruby>');
    });
  });

  describe('previewPost', () => {
    it('入力プレビューでは許可していないHTMLタグと属性を反映しない', () => {
      input.value =
        '<ruby class="ruby" onclick="alert(1)">春<rt data-reading="はる">はる</rt></ruby><strong>危険</strong><tate style="color: red">12</tate><img src="invalid" onerror="alert(1)">';
      controller.previewPost();

      expect(preview.innerHTML).toBe(
        '<ruby>春<rt>はる</rt></ruby>危険<span class="tate">12</span>',
      );
    });
  });

  describe('ruby', () => {
    it('選択範囲をruby要素で囲み、ルビの入力位置へ移動する', () => {
      input.value = '春の歌';
      input.setSelectionRange(0, 1);

      controller.ruby();

      expect(input.value).toBe('<ruby>春<rt></rt></ruby>の歌');
      expect(preview.innerHTML).toBe('<ruby>春<rt></rt></ruby>の歌');
      expect(input.selectionStart).toBe(11);
      expect(document.activeElement).toBe(input);
    });
  });

  describe('upright', () => {
    it('選択範囲を縦中横の記法で囲んでプレビューする', () => {
      input.value = '令和8年';
      input.setSelectionRange(2, 3);

      controller.upright();

      expect(input.value).toBe('令和<tate>8</tate>年');
      expect(preview.innerHTML).toBe('令和<span class="tate">8</span>年');
      expect(input.selectionStart).toBe(16);
    });
  });
});
