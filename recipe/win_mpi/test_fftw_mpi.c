/* Smoke test for the fftw MPI library: 2D forward DFT of an all-ones
 * input must give N0*N1 at DC and zero elsewhere.  Every rank checks
 * its local block analytically, so no reference gather is needed. */
#include <mpi.h>
#include <fftw3.h>
#include <fftw3-mpi.h>
#include <math.h>
#include <stdio.h>

int main(int argc, char **argv) {
    const ptrdiff_t N0 = 12, N1 = 8;
    ptrdiff_t local_n0, local_0_start, alloc;
    double local_err = 0.0, max_err = 0.0;
    int rank, failed;

    MPI_Init(&argc, &argv);
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    fftw_mpi_init();

    alloc = fftw_mpi_local_size_2d(N0, N1, MPI_COMM_WORLD,
                                    &local_n0, &local_0_start);
    fftw_complex *data = fftw_alloc_complex(alloc);
    for (ptrdiff_t i = 0; i < local_n0; ++i)
        for (ptrdiff_t j = 0; j < N1; ++j) {
            data[i * N1 + j][0] = 1.0;
            data[i * N1 + j][1] = 0.0;
        }

    fftw_plan plan = fftw_mpi_plan_dft_2d(N0, N1, data, data, MPI_COMM_WORLD,
                                         FFTW_FORWARD, FFTW_ESTIMATE);
    if (!plan) {
        fprintf(stderr, "fftw_mpi_plan_dft_2d failed\n");
        MPI_Abort(MPI_COMM_WORLD, 1);
    }
    fftw_execute(plan);

    for (ptrdiff_t i = 0; i < local_n0; ++i)
        for (ptrdiff_t j = 0; j < N1; ++j) {
            double expected = ((local_0_start + i == 0 && j == 0)
                               ? (double)(N0 * N1) : 0.0);
            local_err = fmax(local_err, fabs(data[i * N1 + j][0] - expected));
            local_err = fmax(local_err, fabs(data[i * N1 + j][1]));
        }
    MPI_Allreduce(&local_err, &max_err, 1, MPI_DOUBLE, MPI_MAX,
                  MPI_COMM_WORLD);

    failed = !(max_err < 1e-9);
    MPI_Bcast(&failed, 1, MPI_INT, 0, MPI_COMM_WORLD);
    if (rank == 0)
        printf("fftw mpi 2d-dft smoke test: max_err=%.3g -> %s\n",
               max_err, failed ? "FAIL" : "PASS");

    fftw_destroy_plan(plan);
    fftw_free(data);
    fftw_mpi_cleanup();
    MPI_Finalize();
    return failed;
}