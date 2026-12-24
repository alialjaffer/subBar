.PHONY: app test run install check-csv icon uninstall clean

ifeq ($(shell uname -s),Linux)
app:
	./scripts/linux/build-app.sh

test:
	./scripts/linux/test.sh

run: app
	./scripts/linux/run-app.sh

install: app
	./scripts/linux/install-app.sh

uninstall:
	./scripts/linux/uninstall-app.sh
else
app:
	./scripts/build-app.sh

test:
	./scripts/swiftpm.sh test

run: app
	open build/subBar.app

install: app
	./scripts/install-app.sh

uninstall:
	pkill -x Subbar || true
	rm -rf /Applications/subBar.app
endif

check-csv:
	./scripts/swiftpm.sh run --quiet CheckSheet "$(FILE)"

icon:
	./scripts/make-icon.sh

clean:
	rm -rf .build build
