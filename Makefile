.PHONY: app test run install icon release clean

app:
	./scripts/build-app.sh

test:
	./scripts/swiftpm.sh test

run: app
	open build/Subbar.app

install: app
	pkill -x Subbar || true
	rm -rf /Applications/Subbar.app
	ditto build/Subbar.app /Applications/Subbar.app
	open /Applications/Subbar.app

icon:
	./scripts/make-icon.sh

release:
	./scripts/release.sh

clean:
	rm -rf .build build
