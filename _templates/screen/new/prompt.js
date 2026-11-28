module.exports = {
  prompt: ({ prompter, args }) => {
    // Non-interactive: hygen screen new my_screen --feature my_feature --formData false
    //                  hygen screen new my_screen --feature my_feature --formData true --formKeys "email,name" --widgets "header"
    if (args.formData !== undefined) {
      return Promise.resolve({
        feature: args.feature || args.name,
        formData: args.formData === 'true',
        formKeys: args.formKeys ? args.formKeys.split(',') : [],
        widgets: args.widgets ? args.widgets.split(',') : [],
      });
    }
    return prompter.prompt([
      {
        type: 'input',
        name: 'feature',
        message: 'Feature folder name (defaults to screen name):',
        initial: args.name,
      },
      {
        type: 'confirm',
        name: 'formData',
        default: false,
        message: 'Does this screen have forms?',
      },
      {
        type: 'input',
        name: 'formKeys',
        message: 'Write the name of form keys in comma separated values.',
        result: (data) => {
          if (!data) return [];
          return data.split(',');
        },
      },
      {
        type: 'input',
        name: 'widgets',
        message: 'Write the name of widgets in comma separated values.',
        result: (data) => {
          if (!data) return [];
          return data.split(',');
        },
      },
    ]);
  },
};
