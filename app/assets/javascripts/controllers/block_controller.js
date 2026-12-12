import { Controller } from '@hotwired/stimulus';
import { Turbo } from '@hotwired/turbo-rails';

export default class extends Controller {
  clearCache({ detail: { success } }) {
    // 戻る操作でブロック前の短歌や通知を復元しない。
    if (success) Turbo.cache.clear();
  }
}
