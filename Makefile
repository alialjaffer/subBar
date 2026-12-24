.PHONY: app test run install check-csv icon uninstall clean

app:
	./scripts/build-app.sh

test:
	./scripts/swiftpm.sh test

run: app
	open build/subBar.app

install: app
	./scripts/install-app.sh

check-csv:
	./scripts/swiftpm.sh run --quiet CheckSheet "$(FILE)"

icon:
	./scripts/make-icon.sh

uninstall:
	pkill -x Subbar || true
	rm -rf /Applications/subBar.app

clean:
	rm -rf .build build
