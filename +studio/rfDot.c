/* Windows x64 MATLAB MEX, real double vectors. No reassociation. */
typedef unsigned long long Size;
typedef struct mxArray_tag mxArray;
extern Size mxGetNumberOfElements(const mxArray *);
extern _Bool mxIsDouble(const mxArray *);
extern _Bool mxIsComplex(const mxArray *);
extern _Bool mxIsSparse(const mxArray *);
extern double *mxGetPr(const mxArray *);
extern mxArray *mxCreateDoubleScalar(double);
extern void mexErrMsgTxt(const char *);
int _fltused=0;
__declspec(dllexport) void mexFunction(int nl,mxArray **out,int nr,const mxArray **in){
 if(nr!=2||nl>1) mexErrMsgTxt("Two real double vectors required.");
 Size n=mxGetNumberOfElements(in[0]);
 for(int k=0;k<2;k++)if(!mxIsDouble(in[k])||mxIsComplex(in[k])||mxIsSparse(in[k])||mxGetNumberOfElements(in[k])!=n)mexErrMsgTxt("Expected equal full real doubles.");
 const double *a=mxGetPr(in[0]),*b=mxGetPr(in[1]);
 double s[32]={0};int strides[]={8,16,4,2,1};
 for(Size i=0;i<n;i++)s[i%32]=__builtin_fma(a[i],b[i],s[i%32]);
 for(int k=0,mask=0;k<5;k++){
   mask|=strides[k];
   for(int j=0;j<32;j++)if(!(j&mask))s[j]+=s[j+strides[k]];
 }
 out[0]=mxCreateDoubleScalar(s[0]);
}

