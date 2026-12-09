import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static values = {
    elementToRemove: String,
  };

  get rootElement() {
    return this.element.closest(this.elementToRemoveValue);
  }

  connect() {
    // console.log('BtnRemoveController connected', this, this.element);
    this.element.classList.add('btn-remove-filter', 'position-absolute');
    this.removeElement = this.removeElement.bind(this);
    this.element.addEventListener('click', this.removeElement);
  }

  disconnect() {
    this.element.removeEventListener('click', this.removeElement);
  }

  removeElement(event) {
    // console.log('BtnRemoveController removeFilter', event);
    if (!this.elementToRemoveValue) {
      return;
    }

    const root = this.rootElement;
    if (root) {
      const parent = root.parentElement;
      root.remove();
      parent?.dispatchEvent(new CustomEvent('btn-remove:removed', {
        detail: { value: root },
        bubbles: true
      }));
    }
  }

  clearElementValue() {
    const inputs = this.rootElement.querySelectorAll('input, select');
    inputs.forEach((input) => {
      if (input.tagName === 'INPUT') {
        input.value = '';
      } else if (input.tagName === 'SELECT') {
        if (input.getAttribute('data-choice') === 'active') {
          const controllerName = input.closest('[data-controller]').getAttribute('data-controller');
          const controller = this.application.getControllerForElementAndIdentifier(input.closest('[data-controller]'), controllerName);
          controller.clearSelection();
        } else
          input.selectedIndex = -1;
      }
    });
  }
}
