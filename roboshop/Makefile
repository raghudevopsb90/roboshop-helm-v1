default:
	helm package . && aws s3 cp *.tgz s3://rdb90-helm/ --no-overwrite

