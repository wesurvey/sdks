module.exports = {
  dependency: {
    platforms: {
      android: {
        sourceDir: './android',
        packageImportPath: 'import cn.wesurvey.rn.WeSurveyPackage;',
        packageInstance: 'new WeSurveyPackage()',
      },
      ios: {},
    },
  },
};
