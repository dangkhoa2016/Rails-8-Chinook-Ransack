import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['turboFrame', 'errorContainer'];
  static values = { backdropZindex: Number }

  static sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  get isModalOpen() {
    return this.modal?._isShown;
  }

  get zIndexClass() {
    return this.backdropZindexValue || 1055;
  }

  get abortReason() {
    return 'Aborted by user';
  }

  get confirmButton() {
    return this.element.querySelector('[data-confirm-yes]');
  }

  handleBeforeFetchResponse(event) {
    this.abortController = null;

    if (event.currentTarget.tagName === 'TURBO-FRAME')
      this.handleTurboFrameResponse(event);
    else if (event.currentTarget.tagName === 'FORM') {
      const handleModal = event.target.getAttribute('data-handle-modal');

      if (handleModal && handleModal !== this.turboFrameTargetId)
        this.handleByTarget(event);
      else
        this.handleFormResponse(event);
    }
  }

  handleTurboClickEvent(event) {
    this.removeDisabledAttribute();

    this.triggerElement = event.target;

    if (this.triggerElement.getAttribute('data-disable-on-request') === 'true') {
      this.triggerElement.setAttribute('disabled', 'disabled');
      this.triggerElement.classList.add('disabled');
    }

    const disableText = this.triggerElement.getAttribute('data-disable-with');
    if (disableText) {
      let text = this.triggerElement.textContent;
      this.triggerElement.textContent = disableText;

      this.triggerElement.setAttribute('data-original-text', text);
    }
  }

  setModalHeader() {
    const modalHeader = this.element.querySelector('.modal-header');
    if (!modalHeader)
      return;

    const title = this.triggerElement.getAttribute('data-modal-title') || this.defaultModalHeader;
    modalHeader.querySelector('.modal-title').textContent = title;
  }

  handleTurboSubmitStartEvent(event) {
    this.removeDisabledAttribute();

    this.triggerElement = event.detail.formSubmission.submitter;

    this.triggerElement.setAttribute('disabled', 'disabled');
    this.triggerElement.classList.add('disabled');
    const disableText = this.triggerElement.getAttribute('data-disable-with');
    if (disableText) {
      let text = this.triggerElement.textContent;
      if (this.triggerElement.tagName === 'INPUT') {
        text = this.triggerElement.value;
        this.triggerElement.value = disableText;
      } else
        this.triggerElement.textContent = disableText;

      this.triggerElement.setAttribute('data-original-text', text);
    }
  }

  initializeElementHandlers(event) {
    let parentNode = (event && event.target) ? event.target : (event && event.tagName ? event : null);
    if (!parentNode)
      parentNode = document;

    const elements = parentNode.querySelectorAll('[data-turbo-frame]');
    elements.forEach((element) => {
      const frameId = element.getAttribute('data-turbo-frame');
      if (!frameId)
        return;

      const modal = document.querySelector(`[data-controller="modals"].${frameId}`);
      const controller = this.application.getControllerForElementAndIdentifier(modal, 'modals');

      if (!controller)
        return;

      if (element.classList.contains('event-added')) 
        return;

      element.classList.add('event-added');

      if (element.tagName === 'FORM') {
        element.addEventListener('turbo:submit-start', controller.handleTurboSubmitStartEvent);
        element.addEventListener('turbo:before-fetch-request', controller.awaitHandleBeforeFetchRequest);
        element.addEventListener('turbo:before-fetch-response', controller.handleBeforeFetchResponse);
        element.addEventListener('turbo:fetch-request-error', controller.handleFormFetchRequestError);
      } else
        controller.registerElementClickHandler(element);
    });
  }

  registerElementClickHandler(element) {
    const confirmMessage = element.getAttribute('data-turbo-confirm');
    if (confirmMessage) {
      element.addEventListener('click', (e) => {
        e.preventDefault();

        this.backupConfirmMessage = confirmMessage;
        this.setFrameContent(confirmMessage);
        if (this.confirmButton) {
          const confirmYes = element.getAttribute('data-confirm-yes') || 'Yes';
          this.confirmButton.classList.remove('d-none');
          this.confirmButton.textContent = confirmYes;
        }

        this.openModalByTriggerElement(e, element, false);
      });
      return;
    }

    let alertMessage = element.getAttribute('data-alert');
    if (alertMessage) {
      element.addEventListener('click', (e) => {
        e.preventDefault();
        this.setFrameContent(alertMessage);
        this.openModalByTriggerElement(e, element, false);
      });
      return;
    }

    alertMessage = element.getAttribute('data-alert-selector');
    if (alertMessage) {
      element.addEventListener('click', (e) => {
        e.preventDefault();
        const alertElement = document.querySelector(alertMessage);
        if (alertElement)
          this.setFrameContent(alertElement.innerHTML);
        this.openModalByTriggerElement(e, element, false);
    });
      return;
    }

    element.addEventListener('turbo:click', this.handleTurboClickEvent);
  }

  handleFetchRequestError(event) {
    event.preventDefault();

    if (event.detail.error === this.abortReason)
      return;

    this.modal.forceClose = true;
    this.forceCloseModal(event);
    this.constructor.sleep(1000).then(() => {
      this.modal.forceClose = false;
    });
    this.removeDisabledAttribute();
  }

  handleTurboFrameFetchRequestError(event) {
    console.log('turbo:fetch-request-error on turbo-frame fired', event);
    this.handleFetchRequestError(event);
  }

  handleFormFetchRequestError(event) {
    console.log('turbo:fetch-request-error on form fired', event);
    this.handleFetchRequestError(event);
  }

  initializeFrameEventHandlers(element) {
    if (!element)
      element = this.turboFrameTarget;

    if (element.classList.contains('event-added'))
      return;

    element.classList.add('event-added');
    element.addEventListener('turbo:fetch-request-error', this.handleTurboFrameFetchRequestError);
    element.addEventListener('turbo:frame-load', this.initializeElementHandlers);
    element.addEventListener('turbo:before-fetch-response', this.handleBeforeFetchResponse);
    element.addEventListener('turbo:before-fetch-request', this.awaitHandleBeforeFetchRequest);
  }

  bindRetryButtonClickHandler() {
    this.errorContainerTargets.forEach((container) => {
      const retryButton = container.querySelector('.retry-button');
      if (retryButton)
        retryButton.addEventListener('click', this.retryRequest);
    });
  }

  bindConfirmButtonClickHandler() {
    if (!this.confirmButton)
      return;

    this.confirmButton.addEventListener('click', (modalEvent) => {
      modalEvent.preventDefault();
      this.fireConfirmAction(modalEvent);
    });
  }

  handleModalClose(event) {
    const { detail } = event || {};
    const { isAbort } = detail || {};
    if (isAbort) {
      this.confirmButton.classList.remove('d-none');
      this.abortController.abort(this.abortReason);
      this.abortController = null;
    }
    this.setFrameContent(this.backupConfirmMessage);
    event.target.removeEventListener('modals-controller:close', this.handleModalClose);
  }

  fireConfirmAction(modalEvent) {
    const handleModal = this.getHandleModalController();
    this.abortController = new AbortController();
    if (handleModal) {
      handleModal.abortController = this.abortController;
      handleModal.element.addEventListener('modals-controller:close', this.handleModalClose);

      handleModal.openModalByTriggerElement(modalEvent, this.triggerElement, true);
    }
    else
      this.setLoading();
  
    this.confirmButtonClicked = true;
    const event = new CustomEvent('turbo:click', {
      cancelable: true,
      bubbles: true,
      composed: true,
      detail: {
        url: this.triggerElement.getAttribute('href'),
        originalEvent: modalEvent
      }
    });

    this.confirmButton.classList.add('d-none');
    this.triggerElement.dispatchEvent(event);
  }

  getHandleModalController() {
    const handleModal = this.triggerElement.getAttribute('data-handle-modal');
    if (handleModal) {
      const modal = document.querySelector(`[data-controller="modals"].${handleModal}`);
      return this.application.getControllerForElementAndIdentifier(modal, 'modals');
    }
  }

  retryRequest(modalEvent) {
    this.setLoading();
    this.hideErrorContainers();
    if (this.confirmButtonClicked && this.confirmButton)
      this.fireConfirmAction(modalEvent);
    else
      this.triggerElement.click();
  }

  parseContentAndDisplayError(response) {
    const contentType = response.headers.get('Content-Type');
    if (!contentType) {
      this.setFrameContent('Error: Unable to process your request.');
      return;
    }

    if (contentType.includes('text/html')) {
      response.text()
      .then(this.displayErrorFromHtml.bind(this))
      .catch(() => this.setFrameContent('Error: Unable to process your request.'));
    } else if (contentType.includes('application/json')) {
      response.json().then(this.displayErrorFromJson.bind(this));
    }
  }

  /*
  reinitializeFrameContent(html) {
    try {
      const parser = new DOMParser();
      const doc = parser.parseFromString(html, 'text/html');
      const turboStreams = doc.querySelectorAll('turbo-stream');
      turboStreams.forEach((frame) => {
        const frameId = frame.getAttribute('target');
        const currentFrame = document.getElementById(frameId);
        if (currentFrame) {
          if (frameId === this.turboFrameTargetId && !currentFrame.getAttribute('data-modal-target'))
            currentFrame.setAttribute('data-modal-target', 'turboFrame');
          this.initializeElementHandlers(currentFrame);
          this.initializeFrameEventHandlers(currentFrame);
        }
      });
    } catch (e) {
      console.log('Error parsing the frame HTML:', e);
    }
  }
  */

  displayErrorFromHtml(html) {
    try {
      const parser = new DOMParser();
      const doc = parser.parseFromString(html, 'text/html');
      const errorTitle = doc.querySelector('title') ? doc.querySelector('title').textContent : 'Unknown Error';
      const errorContent = this.extractHtmlErrorContent(doc.body);

      this.setFrameContent(`
      <div class='alert-danger alert'>
      Error:<br/>${errorTitle}<br/>Details:<br/>${errorContent}
      </div>`);
    } catch (e) {
      console.log('Error parsing the response HTML:', e);
      this.setFrameContent('Error: Unable to process your request.');
    }

    this.showErrorContainers();
  }

  extractHtmlErrorContent(body) {
    const header = body.querySelector('header');
    const header2 = body.querySelector('#container > h2');
    let bodyFrame = body.querySelector('#frame-source-0-0');
    const exceptionFrame = body.querySelector('.exception-message') || body.querySelector('#container > pre');
    
    // Add 'table' and 'table-striped' classes to any table inside bodyFrame
    if (bodyFrame) {
      const table = bodyFrame.querySelector('table');
      if (table) {
        table.classList.add('table', 'table-striped');
      }
    } else {
      bodyFrame = body.querySelector('.rails-default-error-page');
    }

    return `
      <div class='error-header mb-2'>${header ? header.innerText : ''}</div>
      <div class='error-header2 mb-2'>${header2 ? header2.innerText : ''}</div>
      <div class='error-exception'>${exceptionFrame ? exceptionFrame.innerHTML : ''}</div>
      <div class='error-body'>${bodyFrame ? bodyFrame.innerHTML : ''}</div>
    `;
  }

  displayErrorFromJson(json) {
    const errorHeader = json.error || 'An unexpected error occurred.';
    this.setFrameContent(`
      <div class='error-header mb-2'>${errorHeader}</div>
      <div class='alert-danger alert'>JSON Error:<br/>${JSON.stringify(json, null, 2)}</div>
    `);
    this.showErrorContainers();
  }

  setFrameContent(content) {
    this.turboFrameTarget.innerHTML = content;
  }

  setLoading() {
    this.setFrameContent(`
    <div class='text-center'>
      <div class='spinner-border text-primary' role='status'>
        <span class='visually-hidden'>Loading...</span>
      </div>
    </div>
    `);
  }

  openModal(event, setLoading = true) {
    if (!this.isModalOpen) {
      this.hideErrorContainers();
      this.setModalHeader();

      if (setLoading)
        this.setLoading();
      this.modal.show();
    }
  }

  openModalByTriggerElement(event, element = null, setLoading = false) {
    if (!element)
      element = this.event.target;

    if (this.triggerElement)
      this.removeDisabledAttribute();

    this.triggerElement = element;
    const closable = element.getAttribute('data-closable');
    this.modal._config.backdrop = (closable == null || closable.toString() === 'true') ? true : 'static';

    this.openModal(event, setLoading);
  }

  closeModal(event) {
    // if (this.confirmButton)
    //   this.confirmButton.classList.add('d-none');
    this.modal._config.backdrop = true;
    this.backupConfirmMessage = null;
    this.confirmButtonClicked = false;
    this.modal.hide();
  }

  getFrameId(event) {
    if (event.target.tagName === 'TURBO-FRAME')
      return event.target.id;
    else
      return event.target.getAttribute('data-turbo-frame');
  }
}
