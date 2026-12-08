default:
	rm -f *.tgz
	helm package .
	@for f in *.tgz; do \
		if aws s3api head-object --bucket rdb90-helm --key "$$f" >/dev/null 2>&1; then \
			echo "Error: $$f already exists in s3://rdb90-helm/" >&2; \
			exit 1; \
		fi; \
		aws s3 cp "$$f" s3://rdb90-helm/; \
	done

