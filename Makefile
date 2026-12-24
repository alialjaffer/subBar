.PHONY: app test run install check-csv icon uninstall clean

app:
	./scripts/build-app.sh

test:
	./scripts/swiftpm.sh test

run: app
	open build/Subbar.app

install: app
	./scripts/install-app.sh

check-csv:
	./scripts/swiftpm.sh run --quiet CheckSheet "$(FILE)"

icon:
	./scripts/make-icon.sh

uninstall:
	pkill -x Subbar || true
	rm -rf /Applications/Subbar.app

clean:
	rm -rf .build build
