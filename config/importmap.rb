# Pin npm packages by running ./bin/importmap

pin "application"
pin "checkbox_service"
pin "session_storage_service"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "bootstrap", to: "bootstrap.min.js"
pin "@popperjs/core", to: "popper.min.js"
pin "choices.js", to: "choices.js"

pin "chart.js", to: "report-chart.js"
